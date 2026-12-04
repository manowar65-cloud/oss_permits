class PaymentReminderJob < ActiveJob::Base
  queue_as :default

  def perform(record_type, record_id)
    record = record_type.constantize.find_by(id: record_id)
    return unless record

    # Only send reminders for records that require payment
    return unless record.status == 8 # payment_required

    # Check if payment deadline has passed or is approaching
    return unless record.respond_to?(:due_date) && record.due_date

    days_until_due = (record.due_date - Time.current).to_i / 1.day
    days_overdue = (Time.current - record.due_date).to_i / 1.day

    if days_overdue > 0
      send_overdue_payment_reminder(record, days_overdue)
    elsif days_until_due <= 3
      send_urgent_payment_reminder(record, days_until_due)
    elsif days_until_due <= 7
      send_standard_payment_reminder(record, days_until_due)
    end
  end

  private

  def send_standard_payment_reminder(record, days_until_due)
    recipients = find_payment_recipients(record)

    recipients.each do |user|
      create_payment_notification(record, user, 'standard', days_until_due)
      send_payment_email(record, user, 'standard', days_until_due)
    end

    Rails.logger.info("Standard payment reminder sent for #{record.class.name}##{record.id} (#{days_until_due} days until due)")
  end

  def send_urgent_payment_reminder(record, days_until_due)
    recipients = find_payment_recipients(record)

    recipients.each do |user|
      create_payment_notification(record, user, 'urgent', days_until_due)
      send_payment_email(record, user, 'urgent', days_until_due)
    end

    Rails.logger.warn("URGENT payment reminder sent for #{record.class.name}##{record.id} (#{days_until_due} days until due)")
  end

  def send_overdue_payment_reminder(record, days_overdue)
    recipients = find_payment_recipients(record)

    # Add collection department for overdue payments
    collection_users = User.where('role IN (?) OR department = ?', ['manager', 'admin'], 'Collections')
    all_recipients = (recipients + collection_users).uniq

    all_recipients.each do |user|
      create_payment_notification(record, user, 'overdue', -days_overdue)
      send_payment_email(record, user, 'overdue', -days_overdue)
    end

    Rails.logger.error("OVERDUE payment reminder sent for #{record.class.name}##{record.id} (#{days_overdue} days overdue)")
  end

  def find_payment_recipients(record)
    recipients = []

    # Add assigned user if exists
    if record.respond_to?(:assigned_to) && record.assigned_to
      user = User.find_by(id: record.assigned_to)
      recipients << user if user
    end

    # Add contractors (they need to pay)
    if record.respond_to?(:contractor) && record.contractor
      contractor_user = User.find_by(email: record.contractor.email)
      recipients << contractor_user if contractor_user
    end

    # Add clerks who handle payments
    clerks = User.with_role_key(:clerk)
    recipients.concat(clerks)

    recipients.uniq
  end

  def create_payment_notification(record, user, priority, days_diff)
    return unless defined?(InAppNotification) && InAppNotification.table_exists?

    message = case priority
    when 'standard'
      "Payment due in #{days_diff} days: #{record.class.name} ##{record.try(:Permit) || record.id}"
    when 'urgent'
      "Payment due in #{days_diff} days: #{record.class.name} ##{record.try(:Permit) || record.id}"
    when 'overdue'
      "Payment overdue by #{-days_diff} days: #{record.class.name} ##{record.try(:Permit) || record.id}"
    end

    InAppNotification.create!(
      user_id: user.id,
      data: {
        type: 'payment_reminder',
        record_type: record.class.name,
        record_id: record.id,
        priority: priority,
        message: message,
        due_date: record.due_date,
        amount_due: calculate_amount_due(record),
        sent_at: Time.current
      },
      read: false
    )
  end

  def send_payment_email(record, user, priority, days_diff)
    # In a real implementation, this would send actual emails
    # For now, just log the intent
    Rails.logger.info("Would send #{priority} payment reminder email to #{user.email} for #{record.class.name}##{record.id}")
  end

  def calculate_amount_due(record)
    # Calculate the amount due for this permit
    # In a real implementation, this would sum up fees, taxes, etc.
    record.respond_to?(:total_cost) && record.total_cost ? record.total_cost : 0
  end
end