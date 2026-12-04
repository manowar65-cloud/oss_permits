class InAppNotification < ApplicationRecord
  belongs_to :user

  validates :user_id, presence: true
  validates :data, presence: true

  def data_hash
    @data_hash ||= (data.is_a?(String) ? JSON.parse(data) : data)
  end

  scope :unread, -> { where(read: false) }
  scope :read, -> { where(read: true) }
  scope :recent, -> { order(created_at: :desc).limit(50) }
  scope :for_user, ->(user) { where(user: user) }
  scope :by_type, ->(type) { where("data->>'$.type' = ?", type) }
  scope :today, -> { where('created_at >= ?', Time.current.beginning_of_day) }
  scope :this_week, -> { where('created_at >= ?', Time.current.beginning_of_week) }

  def mark_read
    update(read: true, read_at: Time.current)
  end

  def mark_unread
    update(read: false, read_at: nil)
  end

  def self.mark_all_read_for(user)
    unread.for_user(user).update_all(read: true, read_at: Time.current)
  end

  def notification_type
    data_hash['type'] || 'general'
  end

  def notification_title
    data_hash['title'] || 'Notification'
  end

  def notification_message
    data_hash['message'] || ''
  end

  def action_url
    data_hash['action_url'] || '#'
  end

  def record_type
    data_hash['record_type']
  end

  def record_id
    data_hash['record_id']
  end

  def time_ago
    I18n.l(created_at, format: :short) rescue created_at
  end

  def formatted_notification
    {
      type: notification_type,
      title: notification_title,
      message: notification_message,
      url: action_url,
      time: time_ago
    }
  end

  def self.by_type(type)
    where("data LIKE ?", "%\"type\":\"#{type}\"%")
  end
end
