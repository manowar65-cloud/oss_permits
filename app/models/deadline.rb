class Deadline < ApplicationRecord
  belongs_to :trackable, polymorphic: true
  belongs_to :created_by, class_name: 'User', foreign_key: 'created_by_id', optional: true

  validates :trackable_type, presence: true
  validates :trackable_id, presence: true
  validates :deadline_type, presence: true
  validates :due_at, presence: true

  scope :pending, -> { where(completed: false) }
  scope :completed, -> { where(completed: true) }
  scope :overdue, -> { pending.where('due_at < ?', Time.current) }
  scope :upcoming, -> { pending.where('due_at BETWEEN ? AND ?', Time.current, 24.hours.from_now) }
  scope :by_type, ->(type) { where(deadline_type: type) }
  scope :for_record, ->(record) { where(trackable: record) }

  def overdue?
    !completed && due_at < Time.current
  end

  def mark_completed
    update(completed: true, completed_at: Time.current)
  end

  def time_until_due
    return nil if completed?

    if overdue?
      "#{time_ago_in_words(due_at)} overdue"
    else
      "due in #{distance_of_time_in_words(Time.current, due_at)}"
    end
  end

  def formatted_deadline_type
    deadline_type.to_s.titleize.gsub('_', ' ')
  end
end
