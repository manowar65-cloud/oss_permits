class WorkflowNotificationService
  def self.notify(notification_type, record, recipients = nil)
    new(notification_type, record, recipients).send_notifications
  end

  def initialize(notification_type, record, recipients = nil)
    @notification_type = notification_type
    @record = record
    @recipients = if recipients.nil?
                    default_recipients
                  elsif recipients.respond_to?(:to_a)
                    recipients.to_a.compact
                  else
                    Array(recipients).compact
                  end
  end

  def send_notifications
    return unless notifications_enabled?

    # Send email notifications
    send_email_notifications

    # Send in-app notifications
    send_in_app_notifications

    # Send SMS for urgent notifications
    send_sms_notifications if urgent_notification?

    # Log notification
    log_notification
  end

  private

  def send_email_notifications
    return unless WorkflowMailer.respond_to?(@notification_type)

    deliverable_recipients.each do |recipient|
      WorkflowMailer.public_send(@notification_type, @record, recipient).deliver_later
    end
  end

  def send_in_app_notifications
    notification_data = {
      type: @notification_type,
      title: notification_title,
      message: notification_message,
      record_type: @record.class.name,
      record_id: @record.id,
      action_url: record_url
    }

    @recipients.grep(User).each do |user|
      InAppNotification.create!(
        user: user,
        data: notification_data.to_json,
        read: false
      )
    end
  end

  def send_sms_notifications
    return unless sms_enabled?

    @recipients.each do |user|
      next unless user.respond_to?(:phone_number) && user.phone_number.present?

      SmsService.send_notification(
        to: user.phone_number,
        message: sms_message
      )
    end
  end

  def log_notification
    WorkflowNotificationLog.create!(
      notification_type: @notification_type,
      record_type: @record.class.name,
      record_id: @record.id,
      recipients_count: @recipients.size,
      sent_at: Time.current
    )
  end

  def self.applicants_for(record)
    found = []
    found << record.user if record.respond_to?(:user) && record.user
    if record.respond_to?(:created_by) && record.created_by.present?
      found << User.find_by(name: record.created_by)
    end
    found << contractor_for(record)
    found.compact.uniq { |r| r.try(:email).to_s.downcase.presence || r.object_id }
  end

  def self.contractor_for(record)
    case record
    when Electric
      Contractor.find_by(LicenseNumber: record.License_Number.to_s, LicenseClass: record.License_Class) ||
        Contractor.find_by(LicenseNumber: record.License_Number.to_s)
    when Building
      Contractor.find_by(LicenseNumber: record.Contractor_License.to_s)
    when Plumbing
      Contractor.find_by(LicenseNumber: record.Plumber_License_Number.to_s)
    end
  end

  def default_recipients
    applicants = self.class.applicants_for(@record)
    case @notification_type.to_s
    when "permit_submitted"
      User.with_role_key(:admin).or(User.with_role_key(:manager)).or(User.with_role_key(:clerk)).to_a
    when "inspection_required", "inspection_scheduled"
      User.inspectors.to_a
    when "permit_approved", "permit_issued", "payment_required", "payment_received"
      applicants + User.with_role_key(:admin).or(User.with_role_key(:manager)).to_a
    when "permit_rejected", "permit_expired", "permit_under_review"
      applicants
    else
      applicants
    end
  end

  def deliverable_recipients
    Array(@recipients).compact.select { |r| r.respond_to?(:email) && r.email.present? }
  end

  def notification_title
    case @notification_type
    when 'permit_submitted' then 'New Permit Submitted'
    when 'permit_under_review' then 'Permit Under Review'
    when 'inspection_required' then 'Inspection Required'
    when 'inspection_scheduled' then 'Inspection Scheduled'
    when 'inspection_completed' then 'Inspection Completed'
    when 'permit_approved' then 'Permit Approved'
    when 'payment_required' then 'Payment Required'
    when 'payment_received' then 'Payment Received'
    when 'permit_issued' then 'Permit Issued'
    when 'permit_rejected' then 'Permit Rejected'
    when 'permit_expired' then 'Permit Expired'
    else 'Workflow Notification'
    end
  end

  def notification_message
    case @notification_type
    when 'permit_submitted'
      "A new #{@record.class.name.downcase} has been submitted and requires review."
    when 'permit_under_review'
      "Your #{@record.class.name.downcase} is now under review."
    when 'inspection_required'
      "An inspection is required for #{@record.class.name.downcase} ##{@record.id}."
    when 'inspection_scheduled'
      "An inspection has been scheduled for your #{@record.class.name.downcase}."
    when 'inspection_completed'
      "The inspection for your #{@record.class.name.downcase} has been completed."
    when 'permit_approved'
      "Your #{@record.class.name.downcase} has been approved!"
    when 'payment_required'
      "Payment is required for your #{@record.class.name.downcase}."
    when 'payment_received'
      "Payment has been received for your #{@record.class.name.downcase}."
    when 'permit_issued'
      "Your #{@record.class.name.downcase} has been issued!"
    when 'permit_rejected'
      "Your #{@record.class.name.downcase} has been rejected."
    when 'permit_expired'
      "Your #{@record.class.name.downcase} has expired."
    else
      "Workflow update for #{@record.class.name.downcase} ##{@record.id}."
    end
  end

  def sms_message
    # Shorter message for SMS
    case @notification_type
    when 'permit_approved' then "Your permit has been approved!"
    when 'permit_issued' then "Your permit has been issued!"
    when 'inspection_scheduled' then "Inspection scheduled for your permit."
    else notification_title
    end
  end

  def record_url
    opts = Rails.application.config.action_mailer.default_url_options || { host: "localhost" }
    Rails.application.routes.url_helpers.permit_url(
      @record,
      Permit_Type: @record.class.name,
      **opts
    )
  rescue StandardError
    "/permits/#{@record.id}?Permit_Type=#{@record.class.name}"
  end

  def urgent_notification?
    ['permit_approved', 'permit_issued', 'permit_rejected', 'permit_expired'].include?(@notification_type)
  end

  def notifications_enabled?
    # Check global notification settings
    Rails.application.config.workflow_notifications_enabled != false
  end

  def sms_enabled?
    # Check if SMS notifications are enabled
    Rails.application.config.sms_notifications_enabled == true
  end
end