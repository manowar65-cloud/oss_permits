class WorkflowService
  attr_reader :record, :errors

  def initialize(record)
    @record = record
    @errors = []
  end

  def process_status_change
    create_audit_trail
    trigger_notifications
    update_deadlines
    check_escalation_rules
    schedule_follow_up_actions
  end

  def can_transition_to?(new_status, user = nil)
    return false unless record.can_transition_to?(new_status)

    # Check user permissions
    return false if user && !authorized_for_transition?(new_status, user)

    # Check business rules
    business_rules_passed?(new_status)
  end

  def available_transitions(user = nil)
    record.aasm.events.select do |event|
      can_transition_to?(event.name.to_s.sub('!', ''), user)
    end.map(&:name)
  end

  def transition_with_validation(new_status, user = nil, reason = nil)
    @errors = []
    unless can_transition_to?(new_status, user)
      @errors << "Cannot transition to #{new_status}"
      return false
    end

    ActiveRecord::Base.transaction do
      record.send("#{new_status}!")
      create_transition_audit(new_status, user, reason)
    end

    true
  rescue AASM::InvalidTransition => e
    @errors << e.message
    Rails.logger.error("Invalid workflow transition: #{e.message}")
    false
  end

  def calculate_deadlines
    return {} unless record.current_workflow

    deadlines = {}
    current_step = record.current_step

    if current_step&.transition_delay_hours
      deadlines[:auto_transition] = record.created_at + current_step.transition_delay_hours.hours
    end

    if record.respond_to?(:permit_type)
      deadlines[:review_deadline] = calculate_review_deadline
      deadlines[:inspection_deadline] = calculate_inspection_deadline
      deadlines[:approval_deadline] = calculate_approval_deadline
    end

    deadlines
  end

  private

  def create_audit_trail
    AuditTrailService.create(
      action: 'status_changed',
      record: record,
      old_value: record.status_before_last_save,
      new_value: record.status,
      user: Current.user,
      metadata: {
        workflow_id: record.current_workflow_id,
        step_id: record.current_step&.id
      }
    )
  end

  def trigger_notifications
    notification_type = notification_type_for_status(record.status)

    WorkflowNotificationService.notify(
      notification_type,
      record,
      recipients_for_status(record.status)
    )
  end

  def update_deadlines
    deadlines = calculate_deadlines

    deadlines.each do |deadline_type, deadline|
      Deadline.create!(
        trackable: record,
        deadline_type: deadline_type,
        due_at: deadline,
        created_by: Current.user
      )
    end
  end

  def check_escalation_rules
    return unless default_settings[:escalation_enabled]
    return unless record.overdue?

    EscalationService.escalate(record)
  end

  def schedule_follow_up_actions
    settings = default_settings
    case record.status.to_sym
    when :pending_inspection
      InspectionReminderJob.set(wait: settings[:inspection_reminder_hours].hours).perform_later(record.class.name, record.id)
    when :pending_approval
      ApprovalReminderJob.set(wait: settings[:approval_reminder_hours].hours).perform_later(record.class.name, record.id)
    when :payment_required
      PaymentReminderJob.set(wait: settings[:payment_reminder_hours].hours).perform_later(record.class.name, record.id)
    end
  end

  def authorized_for_transition?(new_status, user)
    case new_status.to_sym
    when :submitted
      user.contractor? || user.admin?
    when :under_review
      user.inspector? || user.admin? || user.manager?
    when :approved
      user.admin? || user.manager? || (user.inspector? && record.meets_auto_approval_criteria?)
    when :rejected
      user.admin? || user.manager? || user.inspector?
    else
      user.admin? || user.manager?
    end
  end

  def business_rules_passed?(new_status)
    case new_status.to_sym
    when :approved
      record.inspection_passed? && record.documents_complete?
    when :issued
      record.payment_received? && record.approved_at.present?
    else
      true
    end
  end

  def create_transition_audit(new_status, user, reason)
    WorkflowAudit.create!(
      record: record,
      from_status: record.status_before_last_save,
      to_status: new_status,
      user: user,
      reason: reason,
      workflow_id: record.current_workflow_id,
      step_id: record.current_step&.id
    )
  end

  def notification_type_for_status(status)
    case status.to_sym
    when :submitted then 'permit_submitted'
    when :under_review then 'permit_under_review'
    when :pending_inspection then 'inspection_required'
    when :inspection_scheduled then 'inspection_scheduled'
    when :inspection_completed then 'inspection_completed'
    when :approved then 'permit_approved'
    when :payment_required then 'payment_required'
    when :paid then 'payment_received'
    when :issued then 'permit_issued'
    when :rejected then 'permit_rejected'
    when :expired then 'permit_expired'
    end
  end

  def recipients_for_status(status)
    applicants = WorkflowNotificationService.applicants_for(record)
    staff_reviewers = User.with_role_key(:admin).or(User.with_role_key(:manager)).or(User.with_role_key(:clerk))
    inspectors = User.inspectors
    managers = User.with_role_key(:admin).or(User.with_role_key(:manager))

    case status.to_s.to_sym
    when :submitted
      staff_reviewers.to_a
    when :under_review, :pending_inspection
      inspectors.to_a
    when :approved, :issued, :payment_required, :paid
      applicants + managers.to_a
    else
      applicants
    end
  end

  def calculate_review_deadline
    days = case record.permit_type
           when 'Building' then 5
           when 'Electric' then 3
           when 'Plumbing' then 3
           else 3
           end
    begin
      record.created_at + days.business_days
    rescue TypeError
      record.created_at + days.days
    end
  end

  def calculate_inspection_deadline
    begin
      record.created_at + 10.business_days
    rescue TypeError
      record.created_at + 10.days
    end
  end

  def calculate_approval_deadline
    begin
      record.created_at + 15.business_days
    rescue TypeError
      record.created_at + 15.days
    end
  end

  def default_settings
    @default_settings ||= begin
      appsetting = Appsetting.first
      {
        review_deadline_building: appsetting&.ReviewDeadlineDaysBuilding || 5,
        review_deadline_electric: appsetting&.ReviewDeadlineDaysElectric || 3,
        review_deadline_plumbing: appsetting&.ReviewDeadlineDaysPlumbing || 3,
        inspection_deadline: appsetting&.InspectionDeadlineDays || 10,
        approval_deadline: appsetting&.ApprovalDeadlineDays || 15,
        inspection_reminder_hours: appsetting&.InspectionReminderHours || 24,
        approval_reminder_hours: appsetting&.ApprovalReminderHours || 48,
        payment_reminder_hours: appsetting&.PaymentReminderHours || 72,
        escalation_enabled: appsetting&.EscalationEnabled != false,
        escalation_threshold_hours: appsetting&.EscalationThresholdHours || 48
      }
    end
  end
end