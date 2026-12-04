class InspectionReminderJob < ActiveJob::Base
  queue_as :default

  def perform(record_type, record_id)
    record = record_type.constantize.find_by(id: record_id)
    return unless record

    # Only send reminders for records that are still pending inspection
    return unless record.status == 5 # pending_inspection

    # Check if inspection is overdue (scheduled but not completed)
    return unless record.respond_to?(:due_date) && record.due_date

    # Don't send reminder if inspection is already scheduled
    return if record.status == 6 # inspection_scheduled

    # Calculate how long it's been pending
    days_pending = (Time.current - record.created_at).to_i / 1.day

    # Send reminder based on days pending
    if days_pending >= 7
      send_urgent_inspection_reminder(record)
    elsif days_pending >= 3
      send_standard_inspection_reminder(record)
    end
  end

  private

  def send_standard_inspection_reminder(record)
    # Find assigned inspector or relevant users
    recipients = find_inspection_recipients(record)

    recipients.each do |user|
      # Create in-app notification
      create_inspection_notification(record, user, 'standard')

      # Send email if user has email notifications enabled
      send_inspection_email(record, user, 'standard')
    end

    Rails.logger.info("Inspection reminder sent for #{record.class.name}##{record.id}")
  end

  def send_urgent_inspection_reminder(record)
    # Find supervisors and managers in addition to assigned users
    recipients = find_inspection_recipients(record)
    supervisors = User.with_role_key(:manager).or(User.with_role_key(:admin))

    all_recipients = (recipients + supervisors).uniq

    all_recipients.each do |user|
      create_inspection_notification(record, user, 'urgent')
      send_inspection_email(record, user, 'urgent')
    end

    Rails.logger.warn("URGENT inspection reminder sent for #{record.class.name}##{record.id}")
  end

  def find_inspection_recipients(record)
    recipients = []

    # Add assigned user if exists
    if record.respond_to?(:assigned_to) && record.assigned_to
      user = User.find_by(id: record.assigned_to)
      recipients << user if user
    end

    # Add inspectors with relevant specialties
    inspector_role = case record.class.name.downcase
    when 'building' then 'Building Inspector'
    when 'electric' then 'Electrical Inspector'
    when 'plumbing' then 'Plumbing Inspector'
    else 'Inspector'
    end

    inspectors = User.where('inspector_types LIKE ?', "%#{inspector_role}%")
    recipients.concat(inspectors)

    recipients.uniq
  end

  def create_inspection_notification(record, user, priority)
    return unless defined?(InAppNotification) && InAppNotification.table_exists?

    InAppNotification.create!(
      user_id: user.id,
      data: {
        type: 'inspection_reminder',
        record_type: record.class.name,
        record_id: record.id,
        priority: priority,
        message: "#{priority.titleize} reminder: #{record.class.name} ##{record.try(:Permit) || record.id} requires inspection",
        due_date: record.due_date,
        sent_at: Time.current
      },
      read: false
    )
  end

  def send_inspection_email(record, user, priority)
    # In a real implementation, this would send actual emails
    # For now, just log the intent
    Rails.logger.info("Would send #{priority} inspection reminder email to #{user.email} for #{record.class.name}##{record.id}")
  end
end