class ProcessPaidPermitsJob < ApplicationJob
  queue_as :workflow

  def perform
    processed = StripePaymentService.process_completed_payments
    Rails.logger.info("ProcessPaidPermitsJob: advanced #{processed.size} paid permit(s)")
    processed.size
  end
end
