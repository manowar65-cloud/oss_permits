class Workflow < ApplicationRecord
  # Associations
  has_many :steps, class_name: 'WorkflowStep', dependent: :destroy
  has_many :permit_statuses, through: :steps
  has_many :assigned_permits, class_name: 'Permit', foreign_key: 'current_workflow_id'

  # Validations
  validates :name, presence: true, uniqueness: true
  validates :permit_type, presence: true

  # Scopes
  scope :active, -> { where(is_active: true) }
  scope :by_permit_type, ->(permit_type) { where(permit_type: permit_type) }

  # Instance methods
  def initial_status
    steps.order(:step_order).first&.permit_status&.name&.to_sym || :draft
  end

  def final_statuses
    ['issued', 'rejected', 'expired']
  end

  def status_at_step(step_order)
    steps.find_by(step_order: step_order)&.permit_status&.name&.to_sym
  end

  def next_step_for_status(current_status)
    current_step = steps.joins(:permit_status)
                        .find_by(permit_statuses: { name: current_status.to_s })

    return nil unless current_step

    steps.where('step_order > ?', current_step.step_order)
         .order(:step_order)
         .first
  end

  def allowed_transitions_from(current_status)
    current_step = steps.joins(:permit_status)
                        .find_by(permit_statuses: { name: current_status.to_s })

    return [] unless current_step

    # Return next possible statuses based on workflow configuration
    next_steps = steps.where('step_order > ?', current_step.step_order)
                     .order(:step_order)

    next_steps.map { |step| step.permit_status.name.to_sym }
  end

  def auto_transition_delay_for(status)
    step = steps.joins(:permit_status)
                .find_by(permit_statuses: { name: status.to_s })

    step&.transition_delay_hours
  end

  def requires_notification_for?(status)
    step = steps.joins(:permit_status)
                .find_by(permit_statuses: { name: status.to_s })

    step&.notification_required?
  end

  def conditions_for_status(status)
    step = steps.joins(:permit_status)
                .find_by(permit_statuses: { name: status.to_s })

    step&.conditions || {}
  end

  # Class methods
  def self.default_for_permit_type(permit_type)
    active.by_permit_type(permit_type).first
  end

  def self.create_default_workflows
    # Building Permit Workflow
    building_workflow = find_or_create_by!(
      name: 'Building Permit Workflow',
      permit_type: 'Building'
    ) do |wf|
      wf.is_active = true
      wf.configuration = {
        auto_approval_threshold: 5000,
        review_deadline_days: 5,
        inspection_deadline_days: 10,
        approval_deadline_days: 15
      }.to_json
    end

    create_building_steps(building_workflow) if building_workflow.steps.empty?

    # Electric Permit Workflow
    electric_workflow = find_or_create_by!(
      name: 'Electric Permit Workflow',
      permit_type: 'Electric'
    ) do |wf|
      wf.is_active = true
      wf.configuration = {
        auto_approval_threshold: 2000,
        review_deadline_days: 3,
        inspection_deadline_days: 7,
        approval_deadline_days: 10
      }.to_json
    end

    create_electric_steps(electric_workflow) if electric_workflow.steps.empty?

    # Plumbing Permit Workflow
    plumbing_workflow = find_or_create_by!(
      name: 'Plumbing Permit Workflow',
      permit_type: 'Plumbing'
    ) do |wf|
      wf.is_active = true
      wf.configuration = {
        auto_approval_threshold: 1500,
        review_deadline_days: 3,
        inspection_deadline_days: 7,
        approval_deadline_days: 10
      }.to_json
    end

    create_plumbing_steps(plumbing_workflow) if plumbing_workflow.steps.empty?
  end

  private

  def self.create_building_steps(workflow)
    statuses = [
      { name: 'draft', order: 1, auto_transition: false, delay: nil, notification: false },
      { name: 'submitted', order: 2, auto_transition: false, delay: nil, notification: true },
      { name: 'under_review', order: 3, auto_transition: false, delay: nil, notification: true },
      { name: 'request_info', order: 4, auto_transition: false, delay: nil, notification: true },
      { name: 'approved', order: 5, auto_transition: false, delay: nil, notification: true },
      { name: 'payment_required', order: 6, auto_transition: false, delay: nil, notification: true },
      { name: 'paid', order: 7, auto_transition: false, delay: nil, notification: true },
      { name: 'issued', order: 8, auto_transition: false, delay: nil, notification: true },
      { name: 'pending_inspection', order: 9, auto_transition: false, delay: nil, notification: true },
      { name: 'inspection_scheduled', order: 10, auto_transition: false, delay: nil, notification: true },
      { name: 'inspection_completed', order: 11, auto_transition: false, delay: nil, notification: true }
    ]

    statuses.each do |status_attrs|
      permit_status = PermitStatus.find_or_create_by!(name: status_attrs[:name])

      workflow.steps.create!(
        permit_status: permit_status,
        step_order: status_attrs[:order],
        auto_transition: status_attrs[:auto_transition],
        transition_delay_hours: status_attrs[:delay],
        notification_required: status_attrs[:notification],
        conditions: {}
      )
    end
  end

  def self.create_electric_steps(workflow)
    # Similar to building but with different timing
    statuses = [
      { name: 'draft', order: 1, auto_transition: false, delay: nil, notification: false },
      { name: 'submitted', order: 2, auto_transition: false, delay: nil, notification: true },
      { name: 'under_review', order: 3, auto_transition: true, delay: 24, notification: true },
      { name: 'request_info', order: 4, auto_transition: false, delay: nil, notification: true },
      { name: 'approved', order: 5, auto_transition: false, delay: nil, notification: true },
      { name: 'payment_required', order: 6, auto_transition: false, delay: nil, notification: true },
      { name: 'paid', order: 7, auto_transition: false, delay: nil, notification: true },
      { name: 'issued', order: 8, auto_transition: false, delay: nil, notification: true },
      { name: 'pending_inspection', order: 9, auto_transition: false, delay: nil, notification: true },
      { name: 'inspection_scheduled', order: 10, auto_transition: false, delay: nil, notification: true },
      { name: 'inspection_completed', order: 11, auto_transition: false, delay: nil, notification: true }
    ]

    statuses.each do |status_attrs|
      permit_status = PermitStatus.find_or_create_by!(name: status_attrs[:name])

      workflow.steps.create!(
        permit_status: permit_status,
        step_order: status_attrs[:order],
        auto_transition: status_attrs[:auto_transition],
        transition_delay_hours: status_attrs[:delay],
        notification_required: status_attrs[:notification],
        conditions: {}
      )
    end
  end

  def self.create_plumbing_steps(workflow)
    # Similar to electric but with plumbing-specific rules
    statuses = [
      { name: 'draft', order: 1, auto_transition: false, delay: nil, notification: false },
      { name: 'submitted', order: 2, auto_transition: false, delay: nil, notification: true },
      { name: 'under_review', order: 3, auto_transition: true, delay: 24, notification: true },
      { name: 'request_info', order: 4, auto_transition: false, delay: nil, notification: true },
      { name: 'approved', order: 5, auto_transition: false, delay: nil, notification: true },
      { name: 'payment_required', order: 6, auto_transition: false, delay: nil, notification: true },
      { name: 'paid', order: 7, auto_transition: false, delay: nil, notification: true },
      { name: 'issued', order: 8, auto_transition: false, delay: nil, notification: true },
      { name: 'pending_inspection', order: 9, auto_transition: false, delay: nil, notification: true },
      { name: 'inspection_scheduled', order: 10, auto_transition: false, delay: nil, notification: true },
      { name: 'inspection_completed', order: 11, auto_transition: false, delay: nil, notification: true }
    ]

    statuses.each do |status_attrs|
      permit_status = PermitStatus.find_or_create_by!(name: status_attrs[:name])

      workflow.steps.create!(
        permit_status: permit_status,
        step_order: status_attrs[:order],
        auto_transition: status_attrs[:auto_transition],
        transition_delay_hours: status_attrs[:delay],
        notification_required: status_attrs[:notification],
        conditions: {}
      )
    end
  end
end