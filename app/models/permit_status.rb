class PermitStatus < ApplicationRecord
  # Associations
  has_many :workflow_steps, dependent: :destroy
  has_many :workflows, through: :workflow_steps

  # Validations
  validates :name, presence: true, uniqueness: true
  validates :sort_order, presence: true, numericality: { only_integer: true }

  # Scopes
  scope :active, -> { where(is_active: true) }
  scope :ordered, -> { order(:sort_order) }

  # Instance methods
  def to_sym
    name.parameterize.underscore.to_sym
  end

  def display_name
    name.titleize
  end

  def final_status?
    ['issued', 'rejected', 'expired'].include?(name)
  end

  def initial_status?
    sort_order == 1
  end

  # Class methods
  def self.seed_default_statuses
    default_statuses = [
      { name: 'draft', sort_order: 1, description: 'Permit application started but not submitted' },
      { name: 'submitted', sort_order: 2, description: 'Permit application submitted for review' },
      { name: 'under_review', sort_order: 3, description: 'Permit is being reviewed by staff' },
      { name: 'request_info', sort_order: 4, description: 'Additional information requested from applicant' },
      { name: 'pending_inspection', sort_order: 5, description: 'Permit approved, waiting for inspection' },
      { name: 'inspection_scheduled', sort_order: 6, description: 'Inspection has been scheduled' },
      { name: 'inspection_completed', sort_order: 7, description: 'Inspection has been completed' },
      { name: 'pending_approval', sort_order: 8, description: 'Waiting for final approval' },
      { name: 'approved', sort_order: 9, description: 'Permit has been approved' },
      { name: 'payment_required', sort_order: 10, description: 'Payment is required before issuance' },
      { name: 'paid', sort_order: 11, description: 'Payment has been received' },
      { name: 'issued', sort_order: 12, description: 'Permit has been issued' },
      { name: 'rejected', sort_order: 13, description: 'Permit application was rejected' },
      { name: 'expired', sort_order: 14, description: 'Permit application has expired' }
    ]

    default_statuses.each do |status_attrs|
      find_or_create_by!(name: status_attrs[:name]) do |status|
        status.sort_order = status_attrs[:sort_order]
        status.description = status_attrs[:description]
        status.is_active = true
      end
    end
  end
end