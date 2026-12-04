class WorkflowStep < ApplicationRecord
  # Associations
  belongs_to :workflow
  belongs_to :permit_status

  serialize :conditions, coder: JSON

  # Validations
  validates :step_order, presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :workflow_id, presence: true
  validates :permit_status_id, presence: true
  validates :step_order, uniqueness: { scope: :workflow_id }

  # Scopes
  scope :ordered, -> { order(:step_order) }
  scope :auto_transition, -> { where(auto_transition: true) }
  scope :notification_required, -> { where(notification_required: true) }

  # Instance methods
  def next_step
    workflow.steps.where('step_order > ?', step_order).order(:step_order).first
  end

  def previous_step
    workflow.steps.where('step_order < ?', step_order).order(:step_order).last
  end

  def can_auto_transition?
    auto_transition? && transition_delay_hours.present?
  end

  def auto_transition_delay
    transition_delay_hours&.hours
  end

  def requires_notification?
    notification_required?
  end

  def conditions_met?(record)
    return true if conditions.blank?

    conditions.all? do |condition_key, condition_value|
      case condition_key.to_s
      when 'min_cost'
        record.respond_to?(:total_cost) && record.total_cost >= condition_value
      when 'max_cost'
        record.respond_to?(:total_cost) && record.total_cost <= condition_value
      when 'requires_inspection'
        condition_value == false || (record.respond_to?(:inspection_required?) && record.inspection_required?)
      when 'user_role'
        Current.user&.has_role?(condition_value)
      else
        true # Unknown conditions default to true
      end
    end
  end

  # Class methods
  def self.for_status(workflow, status_name)
    joins(:permit_status).find_by(
      workflow: workflow,
      permit_statuses: { name: status_name }
    )
  end
end