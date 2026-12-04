class WorkflowNotificationJob < ActiveJob::Base
  queue_as :notifications

  def perform(notification_type, record_class, record_id, options = {})
    record = record_class.constantize.find_by(id: record_id)
    return unless record

    recipients = determine_recipients(options)

    WorkflowNotificationService.notify(notification_type, record, recipients)
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.warn("WorkflowNotificationJob: Record not found - #{record_class}:#{record_id}")
  rescue StandardError => e
    Rails.logger.error("WorkflowNotificationJob failed: #{e.message}")
    # Could implement retry logic or error notification here
  end

  private

  def determine_recipients(options)
    if options[:user_id]
      [User.find_by(id: options[:user_id])].compact
    elsif options[:role]
      User.with_role_key(options[:role])
    elsif options[:user_ids]
      User.where(id: options[:user_ids])
    else
      nil # Use default recipients
    end
  end
end