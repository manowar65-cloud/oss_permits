class AuditTrailService
  def self.create(params)
    # Create a comprehensive audit trail entry
    audit_entry = {
      action: params[:action],
      record_type: params[:record].class.name,
      record_id: params[:record].id,
      old_value: params[:old_value],
      new_value: params[:new_value],
      user_id: params[:user]&.id,
      user_name: params[:user]&.name || params[:user]&.email || 'System',
      timestamp: Time.current,
      metadata: params[:metadata] || {},
      ip_address: extract_ip_address(params[:user]),
      user_agent: extract_user_agent(params[:user])
    }

    # Log to Rails logger
    Rails.logger.info("AUDIT: #{audit_entry.to_json}")

    # Store in database if audit table exists
    if defined?(AuditLog) && AuditLog.table_exists?
      AuditLog.create!(
        action: audit_entry[:action],
        record_type: audit_entry[:record_type],
        record_id: audit_entry[:record_id],
        old_value: audit_entry[:old_value],
        new_value: audit_entry[:new_value],
        user_id: audit_entry[:user_id],
        user_name: audit_entry[:user_name],
        metadata: audit_entry[:metadata],
        ip_address: audit_entry[:ip_address],
        user_agent: audit_entry[:user_agent],
        created_at: audit_entry[:timestamp]
      )
    end

    # Status rows are written once by Workflowable#create_status_history_on_change.
    # Do not insert another status_histories row here.

    audit_entry
  end

  private

  def self.extract_ip_address(user)
    # In a real implementation, you'd extract this from the request
    # For now, return nil
    nil
  end

  def self.extract_user_agent(user)
    # In a real implementation, you'd extract this from the request
    # For now, return nil
    nil
  end

  def self.status_symbol_for_value(model_class, value)
    return nil unless value
    key = model_class.statuses.key(value)
    key ? key.to_s : value.to_s
  end
end