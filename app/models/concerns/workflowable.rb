module Workflowable
  extend ActiveSupport::Concern

  included do
    include AASM

    def self.statuses
      {
        draft: 0,
        submitted: 1,
        under_review: 2,
        request_info: 3,
        approved: 4,
        pending_inspection: 5,
        inspection_scheduled: 6,
        inspection_completed: 7,
        payment_required: 8,
        paid: 9,
        issued: 10,
        closed: 11,
        rejected: 12,
        expired: 13
      }
    end

    def self.status_column_name
      column_names.include?('status') ? 'status' : 'Status'
    end

    def status_column_name
      self.class.status_column_name
    end

    def read_status
      read_attribute(status_column_name)
    end

    def write_status(value)
      write_attribute(status_column_name, value)
    end

    # Helper methods for status conversion
    def status_symbol
      self.class.statuses.key(read_status) || :draft
    end

    def status_symbol=(symbol)
      value = self.class.statuses[symbol]
      write_status(value) if value
    end

     # Status definitions with AASM - Complete workflow with inspections
     aasm column: :status do
       state :draft, initial: true
       state :submitted
       state :under_review
       state :request_info
       state :approved
       state :pending_inspection
       state :inspection_scheduled
       state :inspection_completed
       state :payment_required
       state :paid
       state :issued
       state :closed
       state :rejected
       state :expired

       # Define transitions with guards and callbacks
        event :submit do
          transitions from: :draft, to: :submitted, after: :capture_puller_snapshot!
        end

        event :start_review do
          transitions from: :submitted, to: :under_review
        end

        event :request_info do
          transitions from: :under_review, to: :request_info
          transitions from: :request_info, to: :request_info  # Allow multiple requests
        end

        event :provide_info do
          transitions from: :request_info, to: :under_review
        end

        event :approve do
          transitions from: :under_review, to: :approved
          transitions from: :request_info, to: :approved
          after do
            # Set approval flag when permit is approved
            Rails.logger.info("Approve event after callback: respond_to?(:Approval=) = #{respond_to?(:Approval=)}, respond_to?(:approval=) = #{respond_to?(:approval=)}")
            if respond_to?(:Approval=)
              Rails.logger.info("Setting Approval to true")
              self.update_column(:Approval, true)
            elsif respond_to?(:approval=)
              Rails.logger.info("Setting approval to true")
              self.update_column(:approval, true)
            end
          end
        end



       event :mark_inspection_scheduled do
         transitions from: :pending_inspection, to: :inspection_scheduled
       end

       event :complete_inspection do
         transitions from: [:issued, :pending_inspection, :inspection_scheduled], to: :inspection_completed
       end

       event :fail_inspection do
         transitions from: :inspection_scheduled, to: :pending_inspection
       end

       event :require_payment do
         transitions from: :approved, to: :payment_required
         # after do
         #   generate_invoice  # TODO: Implement InvoiceGenerationJob
         # end
       end

       event :mark_paid do
         transitions from: [:approved, :payment_required], to: :paid, guard: :payment_received?
         after do
           # After payment, automatically issue the permit
           issue!
         end
       end

       event :schedule_inspection do
         transitions from: :issued, to: :pending_inspection
         after do
           # Inspection scheduling logic can go here
         end
       end

        event :issue do
          transitions from: :paid, to: :issued
          transitions from: :pending_inspection, to: :issued
            after do
              # Change permit number from APP format to issued format
              approval_value = self.respond_to?(:Approval) ? self.Approval : self.approval
              Rails.logger.info("Permit issuance: #{self.Permit}, approval: #{approval_value}")
              if self.Permit.to_s.include?('APP') && !!approval_value
                old_permit = self.Permit
                new_permit = self.Permit.delete('APP')
                self.update_column(:Permit, new_permit)
                Rails.logger.info("Permit number changed: #{old_permit} -> #{new_permit}")
              end
              # Note: Inspection scheduling is now a manual step, not automatic
            end
        end

        event :close do
          transitions from: [:issued, :pending_inspection, :inspection_scheduled, :inspection_completed], to: :closed
        end

       event :reject do
         transitions from: [:submitted, :under_review, :request_info, :approved, :inspection_completed, :payment_required], to: :rejected
         # after do
         #   notify_rejection  # TODO: Implement notification system
         # end
       end

         event :expire do
           transitions from: [
             :draft, :submitted, :under_review, :approved, :payment_required, :issued,
             :pending_inspection, :inspection_scheduled
           ], to: :expired
           # after do
           #   notify_expiration  # TODO: Implement notification system
           # end
         end

         event :reopen do
           transitions from: :rejected, to: :issued
           transitions from: :expired, to: :issued
           after do
             create_status_history('reopened')
             update_last_activity
           end
         end
      end

      # Custom persistence for AASM to work with integer status column
      def aasm_read_state(*args)
        status_symbol
      end

      def aasm_write_state(new_state, *args)
        Rails.logger.debug "AASM: Writing state #{new_state} (#{self.class.statuses[new_state]})"
        self.status_symbol = new_state
        saved = save
        Rails.logger.debug "AASM: Status set to #{read_status} (#{status_symbol}) saved=#{saved} errors=#{errors.full_messages.join(', ')}"
        saved
      end

      def aasm_write_state_without_persistence(new_state, *args)
        self.status_symbol = new_state
      end



    # Associations
    has_many :status_histories, as: :trackable
    belongs_to :current_workflow, class_name: 'Workflow', optional: true
    has_many :assigned_tasks, as: :assignable

    # Validations - use dynamic column name
    validates status_column_name.to_sym, presence: true, if: -> { self.class.column_names.include?(status_column_name) }

    # Callbacks - use dynamic column name for change detection
    after_save :advance_approved_to_payment_required, if: -> { self.class.column_names.include?(status_column_name) && saved_change_to_attribute?(status_column_name) }
    after_save :create_status_history_on_change, if: -> { self.class.column_names.include?(status_column_name) && saved_change_to_attribute?(status_column_name) }
    after_save :trigger_workflow_actions, if: -> { self.class.column_names.include?(status_column_name) && saved_change_to_attribute?(status_column_name) }
    after_save :handle_permit_issuance, if: -> { self.class.column_names.include?(status_column_name) && saved_change_to_attribute?(status_column_name) }
    after_save :calculate_payment_expiration, if: -> { respond_to?(:expires_at) && saved_change_to_attribute?(:approved_at) }
    after_save :update_activity_timestamp, if: -> { respond_to?(:last_activity_at) && saved_change_to_attribute?(status_column_name) }
    after_create :initialize_workflow

    # Validations
    validate :valid_status_transition, if: -> { self.class.column_names.include?(status_column_name) }

    # Scopes - use dynamic column name
    scope :by_status, ->(status) { where(status_column_name => status) }
    scope :overdue, -> { where('due_date < ? AND ' + status_column_name + ' NOT IN (?)', Time.current, [10, 12, 13]) }
    scope :requires_attention, -> { where(status_column_name => [5, 6]) }
  end

  # Instance methods
  def update_last_activity
    return unless respond_to?(:last_activity_at=)
    update_column(:last_activity_at, Time.current)
  end

  def payment_expiration_days
    setting = Appsetting.first
    setting&.PaymentExpirationDays || 30
  end

  def activity_window_days
    setting = Appsetting.first
    setting&.ActivityWindowDays || 60
  end

  def calculate_payment_expiration
    return unless respond_to?(:expires_at=)
    return if is_ongoing?
    return if read_status == 10 || read_status == 11 || read_status == 13

    if approved_at.present? && read_status != 9 && read_status != 10
      expiration_date = approved_at + payment_expiration_days.days
      update_column(:expires_at, expiration_date)
    end
  end

  def check_payment_expiration
    return unless respond_to?(:expires_at)
    return if is_ongoing?
    return unless expires_at.present?
    return if read_status == 9 || read_status == 10 || read_status == 11 || read_status == 13

    if expires_at < Time.current && read_status == 4
      expire!
    end
  end

  def update_activity_timestamp
    return unless respond_to?(:last_activity_at=)
    return if is_ongoing?

    update_column(:last_activity_at, Time.current)

    if issued_at.present? && read_status == 10
      new_expiration = Time.current + activity_window_days.days
      update_column(:expires_at, new_expiration)
    end
  end

  def check_activity_expiration
    return unless respond_to?(:expires_at)
    return if is_ongoing?
    return unless expires_at.present?
    return unless read_status == 10

    if expires_at < Time.current
      expire!
    end
  end

  def current_step
    return nil unless current_workflow
    # Find workflow step by permit_status_id that matches current status
    status_sym = self.class.statuses.key(read_status)
    permit_status = PermitStatus.find_by(name: status_sym.to_s)
    return nil unless permit_status
    current_workflow.steps.find_by(permit_status_id: permit_status.id)
  end

  def next_possible_transitions
    aasm.events.map(&:name).map(&:to_s)
  end

  def can_transition_to?(new_status)
    # Transition validation for correct workflow: approved → payment → issued → inspection → closed
    current = (attribute_in_database(status_column_name) || read_status).to_i

    # Define valid transitions for complete workflow (using status values)
    valid_transitions = {
      0 => [1],                                               # draft -> submitted
      1 => [2, 12, 13],                                       # submitted -> under_review, rejected, or expired
      2 => [3, 4, 12, 13],                                    # under_review -> request_info, approved, rejected, or expired
      3 => [2, 4, 12],                                        # request_info -> under_review, approved, or rejected
      4 => [8, 13],                                           # approved -> payment_required or expired
      8 => [9, 12, 13],                                       # payment_required -> paid, rejected, or expired
      9 => [10],                                              # paid -> issued
      10 => [5, 7, 11, 13],                                   # issued -> inspection, closed, or expired
      5 => [6, 7, 11],                                        # pending_inspection -> scheduled, completed, or closed
      6 => [7, 5, 11],                                        # inspection_scheduled -> completed, back to pending, or closed
      7 => [11],                                              # inspection_completed -> closed
      11 => [],                                               # closed - no further transitions
      12 => [],                                               # rejected - no further transitions
      13 => []                                                # expired - no further transitions
    }

    expected_next = valid_transitions[current]
    return false unless expected_next

    expected_next.include?(new_status.to_i)
  end

  def calculate_deadlines
    return {} unless current_workflow

    config = current_workflow.configuration || {}
    review_deadline_days = (config['review_deadline_days'] || 7).to_i
    inspection_deadline_days = (config['inspection_deadline_days'] || 14).to_i
    approval_deadline_days = (config['approval_deadline_days'] || 7).to_i

    {
      review_deadline: submitted_at ? submitted_at + review_deadline_days.days : nil,
      inspection_deadline: approved_at ? approved_at + inspection_deadline_days.days : nil,
      approval_deadline: submitted_at ? submitted_at + approval_deadline_days.days : nil
    }.compact
  end

  def deadline_approaching?
    return false unless due_date
    due_date < 3.days.from_now && due_date > Time.current
  end

  def overdue?
    return false unless due_date
    due_date < Time.current && !['issued', 'rejected', 'expired'].include?(read_status.to_i)
  end

  def inspection_passed?
    # Check if inspection requirements are met
    # Look for final inspections that are marked as passed
    inspections.where(InspectionType: 'Final', Pass: true).exists?
  end

  # Public methods for business logic (needed for testing and validation)
  def can_submit?
    # Business rules for submission
    valid? && documents_complete? && fees_calculated?
  end

  def meets_auto_approval_criteria?
    return false unless current_workflow
    config = JSON.parse(current_workflow.configuration) rescue {}
    threshold = config['auto_approval_threshold']&.to_i
    return false unless threshold
    total_cost < threshold && (permit_type&.capitalize != 'Building' || !requires_special_permits?)
  end

   def documents_complete?
     # Check required documents
     required_docs = required_documents
     return false if required_docs.empty?
     documents.where(document_type: required_docs).distinct.count(:document_type) == required_docs.uniq.count
   end

   def fees_calculated?
     # Ensure all fees are calculated
     total_fees.present? && total_fees > 0
   end



   def inspection_passed?
    # Check if inspection requirements are met
    inspections.where(InspectionType: 'Final', Pass: true).exists?
  end

  def payment_received?
    # Check for completed payments in the payments table
    return false unless respond_to?(:payments)
    
    # Check if there's a completed payment for this permit
    payments.exists?(status: :completed)
  end

  private

  def create_status_history(new_status, reason = nil, old_status_override = nil, actor = nil)
    return unless persisted?

    old_status_value = old_status_override || (status_before_last_save || (respond_to?(:read_status_was) ? read_status_was : nil))
    if old_status_value.is_a?(Integer)
      old_status_value = (self.class.statuses.key(old_status_value) || :draft).to_s
    end

    last = status_histories.order(created_at: :desc).first
    if last && last.new_status.to_s == new_status.to_s && last.created_at > 3.seconds.ago
      updates = {}
      updates[:change_reason] = reason if reason.present? && last.change_reason.blank?
      updates[:changed_by] = actor if actor && last.changed_by.blank?
      if old_status_value.present? && (last.old_status.blank? || last.old_status == last.new_status)
        updates[:old_status] = old_status_value
      end
      last.update!(updates) if updates.any?
      return last
    end

    status_histories.create!(
      old_status: old_status_value,
      new_status: new_status,
      changed_by: actor,
      change_reason: reason
    )
  end

  def create_status_history_on_change
    return unless saved_change_to_attribute?(status_column_name)

    old_status_value = attribute_before_last_save(status_column_name)
    new_status_value = read_status

    old_symbol = self.class.statuses.key(old_status_value) || :draft
    new_symbol = self.class.statuses.key(new_status_value) || :draft

    create_status_history(new_symbol.to_s, nil, old_symbol.to_s)
  end

  def workflow_metadata
    {
      workflow_id: current_workflow&.id,
      step_id: current_step&.id,
      due_date: due_date,
      assigned_to: assigned_to,
      priority: priority
    }.compact
  end

  def schedule_auto_transition
    return unless current_step&.auto_transition_delay

    AutoTransitionJob.set(wait: current_step.auto_transition_delay.hours)
                     .perform_later(self.class.name, id, current_step.next_status)
  end

  def schedule_inspection_if_required
    return unless requires_inspection?

    # Automatically transition to pending_inspection after issuing
    schedule_inspection!
  rescue AASM::InvalidTransition
    # If transition fails, log it but don't break the issuing process
    Rails.logger.warn("Could not schedule inspection for #{self.class.name} #{id}")
  end

  def requires_inspection?
    # Define which permit types require inspections
    # For now, require inspections for all approved permits
    # TODO: Add cost-based logic when total_cost method is properly implemented
    case permit_type&.downcase
    when 'building', 'electric', 'plumbing'
      true  # All permits require inspection for now
    else
      false
    end
  end

  def requires_special_permits?
    # Check if permit requires special handling
    false  # Default implementation - override in specific models if needed
  end

  def required_documents
    # Default required documents - can be overridden by specific models
    []
  end

  def total_fees
    # Default total fees calculation - can be overridden by specific models
    0
  end

   public

   def permit_type
     # Default implementation - can be overridden by specific models
     self.class.name.downcase
   end

   def total_cost
     # Default implementation - can be overridden by specific models
     0
   end

   def assigned_inspector_id
     # Default implementation - can be overridden by specific models
     nil
   end

  def notify_reviewer
    WorkflowNotificationJob.perform_later(
      'review_required',
      self.class.name,
      id,
      role: 'inspector'
    )
  end

  def notify_inspector
    WorkflowNotificationJob.perform_later(
      'inspection_scheduled',
      self.class.name,
      id,
      user_id: assigned_inspector_id
    )
  end

  def check_approval_criteria
    # Implement business logic for automatic approval
    if meets_auto_approval_criteria?
      approve!
    else
      # Require manual approval
    end
  end

  def advance_approved_to_payment_required
    return if @advancing_to_payment_required
    return unless read_status == self.class.statuses[:approved]
    return unless may_require_payment?

    @advancing_to_payment_required = true
    require_payment!
  rescue AASM::InvalidTransition => e
    Rails.logger.warn("Could not advance approved permit to payment_required: #{e.message}")
  ensure
    @advancing_to_payment_required = false
  end

  def update_approved_at
    update_column(:approved_at, Time.current)
  end

  def update_issued_at
    update_column(:issued_at, Time.current)
  end

  def generate_invoice
    InvoiceGenerationJob.perform_later(self.class.name, id)
  end

  def send_final_notification
    WorkflowNotificationJob.perform_later(
      'permit_issued',
      self.class.name,
      id,
      user_id: user_id
    )
  end

  def notify_expiration
    WorkflowNotificationJob.perform_later(
      'permit_expired',
      self.class.name,
      id,
      user_id: user_id
    )
  end



   def payment_status
     # Default payment status - can be overridden by specific models
     'completed'
   end

   def documents_complete?
     # Check required documents
     required_docs = required_documents
     return false if required_docs.empty?
     documents.where(document_type: required_docs).distinct.count(:document_type) == required_docs.uniq.count
   end

   def fees_calculated?
     # Ensure all fees are calculated
     total_fees.present? && total_fees > 0
   end

   def valid_status_transition
     return if new_record?  # Skip validation for new records
     return unless self.class.column_names.include?(status_column_name)

     # Only validate if status has actually changed and is different
     old_val = attribute_in_database(status_column_name)
     new_val = read_status
     return if old_val.nil? || old_val == new_val  # Skip if no change or new record

     # Get the previous status from the database, not from memory
     previous_status = old_val

     unless can_transition_to?(new_val)
       errors.add(:status, "Invalid transition from #{previous_status} to #{new_val}")
     end
   end

    def trigger_workflow_actions
      WorkflowTriggerJob.perform_later(self.class.name, id)
    end

    def handle_permit_issuance
      return unless read_status == 10 # issued status

      # Remove 'APP' prefix from permit number when issued
      if respond_to?(:Permit) && self.Permit.present? && self.Permit.include?('APP')
        old_permit = self.Permit
        new_permit = self.Permit.delete('APP')
        update_column(:Permit, new_permit)
        Rails.logger.info("Permit number changed on issuance: #{old_permit} -> #{new_permit}")
      end
    end

    def initialize_workflow
    return unless respond_to?(:permit_type)

    workflow = Workflow.find_by(permit_type: permit_type, is_active: true)
    update_column(:current_workflow_id, workflow.id) if workflow
  end
end