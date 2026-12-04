class ApprovalReminderJob < ActiveJob::Base
  queue_as :default

  def perform(record_type, record_id)
    record = record_type.constantize.find_by(id: record_id)
    return unless record

    # Only send reminders for records that are still under review
    return unless record.status == 2 # under_review

    # Check if approval is overdue
    return unless record.respond_to?(:due_date) && record.due_date

    # Calculate how long it's been under review
    days_under_review = (Time.current - (record.respond_to?(:approved_at) && record.approved_at ? record.approved_at : record.updated_at)).to_i / 1.day

    # Send reminder based on days under review
    if days_under_review >= 14
      send_critical_approval_reminder(record)
    elsif days_under_review >= 7
      send_urgent_approval_reminder(record)
    elsif days_under_review >= 3
      send_standard_approval_reminder(record)
    end
  end

  private

  def send_standard_approval_reminder(record)
    recipients = find_approval_recipients(record, 'standard')

    recipients.each do |user|
      create_approval_notification(record, user, 'standard')
      send_approval_email(record, user, 'standard')
    end

    Rails.logger.info("Standard approval reminder sent for #{record.class.name}##{record.id}")
  end

  def send_urgent_approval_reminder(record)
    recipients = find_approval_recipients(record, 'urgent')

    recipients.each do |user|
      create_approval_notification(record, user, 'urgent')
      send_approval_email(record, user, 'urgent')
    end

    Rails.logger.warn("URGENT approval reminder sent for #{record.class.name}##{record.id}")
  end

  def send_critical_approval_reminder(record)
    recipients = find_approval_recipients(record, 'critical')

    recipients.each do |user|
      create_approval_notification(record, user, 'critical')
      send_approval_email(record, user, 'critical')
    end

    # Also notify supervisors for critical cases
    supervisors = User.with_role_key(:manager).or(User.with_role_key(:admin))
    supervisors.each do |supervisor|
      unless recipients.include?(supervisor)
        create_approval_notification(record, supervisor, 'critical')
        send_approval_email(record, supervisor, 'critical')
      end
    end

    Rails.logger.error("CRITICAL approval reminder sent for #{record.class.name}##{record.id}")
  end

  def find_approval_recipients(record, priority)
    recipients = []

    # Add assigned user if exists
    if record.respond_to?(:assigned_to) && record.assigned_to
      user = User.find_by(id: record.assigned_to)
      recipients << user if user
    end

    # Add clerks and managers who can approve permits
    case priority
    when 'standard'
      # Standard clerks can handle routine approvals
      clerks = User.with_role_key(:clerk).or(User.with_role_key(:manager))
      recipients.concat(clerks)
    when 'urgent', 'critical'
      # Urgent/critical cases need manager approval
      managers = User.with_role_key(:manager).or(User.with_role_key(:admin))
      recipients.concat(managers)
    end

    recipients.uniq
  end

  def create_approval_notification(record, user, priority)
    return unless defined?(InAppNotification) && InAppNotification.table_exists?

    InAppNotification.create!(
      user_id: user.id,
      data: {
        type: 'approval_reminder',
        record_type: record.class.name,
        record_id: record.id,
        priority: priority,
        message: "#{priority.titleize} reminder: #{record.class.name} ##{record.try(:Permit) || record.id} requires approval",
        due_date: record.due_date,
        days_pending: calculate_days_pending(record),
        sent_at: Time.current
      },
      read: false
    )
  end

  def send_approval_email(record, user, priority)
    # In a real implementation, this would send actual emails
    # For now, just log the intent
    Rails.logger.info("Would send #{priority} approval reminder email to #{user.email} for #{record.class.name}##{record.id}")
  end

  def calculate_days_pending(record)
    submitted_at = record.respond_to?(:submitted_at) && record.submitted_at ? record.submitted_at : record.created_at
    (Time.current - submitted_at).to_i / 1.day
  end
end