class WorkflowTriggerJob < ActiveJob::Base
  queue_as :workflow

  def perform(record_class, record_id)
    record = record_class.constantize.find_by(id: record_id)
    return unless record

    WorkflowService.new(record).process_status_change
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.warn("WorkflowTriggerJob: Record not found - #{record_class}:#{record_id}")
  rescue StandardError => e
    Rails.logger.error("WorkflowTriggerJob failed: #{e.message}")
    # Could implement retry logic or error notification here
  end
end