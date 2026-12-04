class SmsService
  def self.send_notification(to:, message:)
    new.send_notification(to: to, message: message)
  end

  def send_notification(to:, message:)
    return false unless enabled?

    log_sms(to: to, message: message)
    true
  end

  def enabled?
    Rails.application.config.sms_notifications_enabled == true
  end

  private

  def log_sms(to:, message:)
    Rails.logger.info "[SMS] To: #{to}, Message: #{message}"
    
    SmsLog.create!(
      to_phone: to,
      message: message,
      sent_at: Time.current,
      status: :logged
    )
  end
end

class SmsLog < ApplicationRecord
  self.table_name = 'sms_logs' rescue nil
  
  if table_exists?
    validates :to_phone, presence: true
    validates :message, presence: true
    
    enum status: { logged: 0, sent: 1, delivered: 2, failed: 3 }
    
    scope :recent, -> { order(created_at: :desc) }
    scope :failed, -> { where(status: :failed) }
  end
end
