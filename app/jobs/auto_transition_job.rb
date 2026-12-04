class AutoTransitionJob < ActiveJob::Base
  queue_as :workflow

  def perform(record_class, record_id, target_status)
    record = record_class.constantize.find_by(id: record_id)
    return unless record

    # Check if auto-transition is still valid
    return unless can_auto_transition?(record, target_status)

    # Perform the transition
    workflow_service = WorkflowService.new(record)
    if workflow_service.transition_with_validation(target_status.to_sym, nil, 'Auto-transition')
      Rails.logger.info("Auto-transition completed: #{record_class}:#{record_id} -> #{target_status}")
    else
      Rails.logger.warn("Auto-transition failed: #{record_class}:#{record_id} -> #{target_status}")
    end
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.warn("AutoTransitionJob: Record not found - #{record_class}:#{record_id}")
  rescue StandardError => e
    Rails.logger.error("AutoTransitionJob failed: #{e.message}")
    # Could implement retry logic here
  end

  private

  def can_auto_transition?(record, target_status)
    # Check if the record is still in a state that allows auto-transition
    return false if record.status != target_status.to_s.sub('!', '')

    # Check if auto-transition is still enabled for this workflow step
    current_step = record.current_step
    return false unless current_step&.auto_transition?

    # Check if any conditions have changed that would prevent auto-transition
    # For example, if a manual review is now required
    !requires_manual_intervention?(record)
  end

  def requires_manual_intervention?(record)
    # Business logic to determine if manual intervention is required
    case record.status.to_sym
    when :under_review
      # Check if there are any flags requiring manual review
      record.respond_to?(:requires_manual_review?) && record.requires_manual_review?
    when :pending_approval
      # Check if approval requires special permissions
      record.respond_to?(:requires_special_approval?) && record.requires_special_approval?
    else
      false
    end
  end
end