class EscalationService
  def self.escalate(record)
    return unless record.respond_to?(:overdue?) && record.overdue?

    # Determine escalation level based on how overdue the record is
    escalation_level = calculate_escalation_level(record)

    # Create escalation notification
    create_escalation_notification(record, escalation_level)

    # Log the escalation
    Rails.logger.info("ESCALATION: Record #{record.class.name}##{record.id} escalated to level #{escalation_level}")

    # Trigger additional actions based on escalation level
    case escalation_level
    when :warning
      send_warning_notification(record)
    when :urgent
      send_urgent_notification(record)
    when :critical
      send_critical_notification(record)
      trigger_supervisor_alert(record)
    end

    escalation_level
  end

  private

  def self.calculate_escalation_level(record)
    return :none unless record.respond_to?(:due_date) && record.due_date

    days_overdue = (Time.current - record.due_date).to_i / 1.day

    case days_overdue
    when 0..2
      :warning
    when 3..7
      :urgent
    else
      :critical
    end
  end

  def self.create_escalation_notification(record, level)
    # Create an in-app notification for escalation
    if defined?(InAppNotification) && InAppNotification.table_exists?
      # Find users who should be notified (supervisors, managers, etc.)
      notified_users = find_escalation_recipients(record, level)

      notified_users.each do |user|
        InAppNotification.create!(
          user_id: user.id,
          data: {
            type: 'escalation',
            record_type: record.class.name,
            record_id: record.id,
            level: level.to_s,
            message: "#{record.class.name} ##{record.try(:Permit) || record.id} is #{level} overdue",
            due_date: record.due_date,
            escalated_at: Time.current
          },
          read: false
        )
      end
    end
  end

  def self.find_escalation_recipients(record, level)
    # In a real implementation, this would find supervisors, managers, etc.
    # For now, return admin users or users assigned to this record
    recipients = []

    # Add assigned user if exists
    if record.respond_to?(:assigned_to) && record.assigned_to
      user = User.find_by(id: record.assigned_to)
      recipients << user if user
    end

    # Add admin users for critical escalations
    if level == :critical
      admin_users = User.with_role_key(:admin).or(User.with_role_key(:manager))
      list = admin_users.respond_to?(:to_a) ? admin_users.to_a : Array(admin_users)
      recipients.concat(list)
    end

    # Ensure at least one recipient
    recipients.uniq
  end

  def self.send_warning_notification(record)
    # Send warning email or notification
    # In a real implementation, this would trigger email jobs
    Rails.logger.info("WARNING: Sending warning notification for #{record.class.name}##{record.id}")
  end

  def self.send_urgent_notification(record)
    # Send urgent email or notification
    Rails.logger.info("URGENT: Sending urgent notification for #{record.class.name}##{record.id}")
  end

  def self.send_critical_notification(record)
    # Send critical email and alerts
    Rails.logger.info("CRITICAL: Sending critical notification for #{record.class.name}##{record.id}")
  end

  def self.trigger_supervisor_alert(record)
    # Trigger supervisor alert (email, SMS, etc.)
    Rails.logger.warn("SUPERVISOR ALERT: #{record.class.name}##{record.id} requires immediate attention")
  end
end