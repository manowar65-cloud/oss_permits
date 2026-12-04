class StripePaymentJob < ApplicationJob
  queue_as :default

  def perform(payment)
    payment = Payment.find(payment) if payment.is_a?(Integer)

    return unless payment.present?
    return unless payment.stripe_payment_intent_id.present?

    service = StripePaymentService.new(payment)
    return unless service.enabled?

    intent = service.confirm_payment_intent(payment.stripe_payment_intent_id)

    if intent&.status == 'succeeded'
      Rails.logger.info "Payment #{payment.payment_number} completed successfully"
    elsif intent.nil?
      Rails.logger.warn "Payment #{payment.payment_number} failed"
    end
  end
end
