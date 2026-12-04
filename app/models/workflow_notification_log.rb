class WorkflowNotificationLog < ApplicationRecord
  validates :notification_type, :record_type, :record_id, :sent_at, presence: true
end
