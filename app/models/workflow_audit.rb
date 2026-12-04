class WorkflowAudit < ApplicationRecord
  belongs_to :record, polymorphic: true
  belongs_to :user, optional: true
  belongs_to :workflow, optional: true
  belongs_to :workflow_step, foreign_key: 'workflow_step_id', optional: true

  validates :record_type, presence: true
  validates :record_id, presence: true
  validates :to_status, presence: true

  scope :recent, -> { order(created_at: :desc) }
  scope :for_record, ->(record) { where(record: record) }
  scope :by_user, ->(user) { where(user: user) }
  scope :by_workflow, ->(workflow) { where(workflow: workflow) }
  scope :in_date_range, ->(start_date, end_date) { where(created_at: start_date..end_date) }

  def formatted_change
    if from_status.present?
      "Changed from #{from_status.titleize} to #{to_status.titleize}"
    else
      "Set status to #{to_status.titleize}"
    end
  end

  def audit_info
    info = {
      change: formatted_change,
      user: user_name,
      workflow: workflow&.name,
      reason: reason,
      timestamp: created_at
    }
    info
  end

  def user_name
    return 'System' unless user

    case user
    when User
      user.name.presence || user.email.presence || 'Unknown User'
    when Contractor
      user.Name.presence || user.Firm.presence || "Contractor #{user.LicenseNumber}"
    else
      user.to_s.presence || 'Unknown'
    end
  end

  def self.audit_summary_for(record, time_range = nil)
    scope = for_record(record)
    scope = scope.in_date_range(time_range[:start], time_range[:end]) if time_range
    scope.recent
  end

  def self.transitions_by_status
    group(:to_status).count
  end

  def self.average_transitions_per_record
    total_records = select(:record_id).distinct.count
    return 0 if total_records.zero?

    count.to_f / total_records
  end
end
