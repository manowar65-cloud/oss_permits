class StatusHistory < ApplicationRecord
  # Associations
  belongs_to :trackable, polymorphic: true
  belongs_to :changed_by, polymorphic: true, optional: true
  # Validations
  validates :trackable_type, presence: true
  validates :trackable_id, presence: true
  validates :new_status, presence: true

  # Scopes
  scope :recent, -> { order(created_at: :desc) }
  scope :by_user, ->(user) { where(changed_by: user) }
  scope :for_record, ->(record) { where(trackable: record) }
  scope :status_changes, -> { where.not(old_status: nil) }
  scope :initial_creations, -> { where(old_status: nil) }

  # Instance methods
  def status_changed?
    old_status != new_status
  end

  def initial_creation?
    old_status.nil?
  end

def changed_by_name
  Rails.logger.debug "[CHANGED_BY_NAME] changed_by class: #{changed_by&.class&.name}, id: #{changed_by&.id}"
  return 'System' unless changed_by

  name = case changed_by.class.name
         when 'User'
           changed_by.try(:name).presence || changed_by.try(:email).presence || 'Unknown User'
         when 'Contractor'
           changed_by.try(:Name).presence || changed_by.try(:Firm).presence || "Contractor #{changed_by.try(:LicenseNumber) || changed_by.id}"
         else
           changed_by.to_s.presence || 'Unknown'
         end

  "#{changed_by.class.name}: #{name}"
end

  def time_since_change
    time_ago_in_words(created_at)
  end

  def formatted_change
    if initial_creation?
      "Created with status: #{new_status.titleize}"
    else
      "Changed from #{old_status.titleize} to #{new_status.titleize}"
    end
  end

  # Class methods
  def self.audit_trail_for(record)
    for_record(record).recent
  end

  def self.deduplicated_for(record)
    rows = for_record(record).recent.to_a
    rows.group_by { |row| [row.new_status.to_s, row.created_at.to_i / 60] }.values.map do |group|
      group.max_by do |row|
        [
          row.changed_by_id.present? ? 1 : 0,
          row.change_reason.present? ? 1 : 0,
          row.old_status.present? && row.old_status != row.new_status ? 1 : 0,
          row.id
        ]
      end
    end.sort_by(&:created_at).reverse
  end

  def self.changes_by_user(user, time_range = nil)
    scope = by_user(user)
    scope = scope.where(created_at: time_range) if time_range
    scope
  end

  def self.status_distribution(time_range = nil)
    scope = all
    scope = scope.where(created_at: time_range) if time_range

    scope.group(:new_status).count
  end
end