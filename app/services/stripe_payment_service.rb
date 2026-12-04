class StripePaymentService
  def initialize(payment)
    @payment = payment
    @settings = load_settings
  end

  def enabled?
    @settings[:payment_gateway_enabled] == true
  end

  def test_mode?
    @settings[:payment_test_mode] == true
  end

  attr_reader :last_error

  def create_payment_intent(return_url: nil)
    return nil unless enabled?
    return nil unless ensure_stripe_configured

    params = {
      amount: (@payment.amount.to_d * 100).to_i,
      currency: "usd",
      metadata: {
        payment_number: @payment.payment_number,
        paymentable_type: @payment.paymentable_type,
        paymentable_id: @payment.paymentable_id.to_s
      },
      description: "Permit Payment - #{@payment.payment_number}"
    }
    params[:receipt_email] = @payment.payer_email if @payment.payer_email.present?
    if self.class.mock?
      params[:payment_method_types] = ["card"]
    else
      params[:automatic_payment_methods] = { enabled: true }
    end

    intent = Stripe::PaymentIntent.create(params)

    @payment.update(stripe_payment_intent_id: intent.id)
    intent
  rescue Stripe::StripeError => e
    Rails.logger.error "Stripe PaymentIntent creation failed: #{e.message}"
    @last_error = e.message
    nil
  end

  def retrieve_payment_intent(intent_id = nil)
    return nil unless enabled?
    return nil if intent_id.nil?
    return nil unless ensure_stripe_configured
    Stripe::PaymentIntent.retrieve(intent_id)
  rescue Stripe::StripeError => e
    Rails.logger.error "Stripe PaymentIntent retrieval failed: #{e.message}"
    @last_error = e.message
    nil
  end

  def confirm_payment_intent(intent_id)
    return nil unless enabled?
    return nil unless ensure_stripe_configured
    intent = Stripe::PaymentIntent.confirm(intent_id)
    handle_payment_result(intent, intent_id)
  rescue Stripe::StripeError => e
    Rails.logger.error "Stripe PaymentIntent confirmation failed: #{e.message}"
    @payment.mark_failed(e.message)
    nil
  end

  def self.process_completed_payments
    processed = []
    Payment.completed.includes(:paymentable).find_each do |payment|
      record = payment.paymentable
      next unless record.respond_to?(:mark_paid!)
      next unless record.payment_required? || record.approved?

      new(payment).advance_paid_permit
      record.reload
      processed << payment if record.paid? || record.issued?
    end
    processed
  end

  def advance_paid_permit
    trigger_workflow_transition
  end

  def confirm_test_payment
    return nil unless self.class.mock?
    return nil unless ensure_stripe_configured
    return nil if @payment.stripe_payment_intent_id.blank?

    intent = Stripe::PaymentIntent.confirm(
      @payment.stripe_payment_intent_id,
      { payment_method: "pm_card_visa" }
    )
    # stripe-mock validates the API call but does not advance PaymentIntent
    # status to succeeded. Complete the local payment after a successful call.
    if intent.status != "succeeded"
      @payment.mark_completed(intent.id)
      trigger_workflow_transition
      return Struct.new(:id, :status).new(intent.id, "succeeded")
    end

    handle_payment_result(intent, intent.id)
  rescue Stripe::StripeError => e
    Rails.logger.error "Stripe mock confirm failed: #{e.message}"
    @payment.mark_failed(e.message)
    nil
  end

  def handle_payment_result(intent, intent_id = nil)
    intent_id ||= intent.try(:id)

    case intent.status
    when 'succeeded'
      @payment.mark_completed(intent_id)
      trigger_workflow_transition
      intent
    when 'processing'
      @payment.mark_processing
      intent
    when 'requires_payment_method', 'requires_action'
      intent
    when 'canceled'
      @payment.mark_failed('Payment canceled')
      nil
    else
      intent
    end
  end

  def handle_webhook_event(event)
    return unless enabled?

    case event.type
    when 'payment_intent.succeeded'
      handle_successful_payment(event.data.object)
    when 'payment_intent.payment_failed'
      handle_failed_payment(event.data.object)
    when 'payment_intent.canceled'
      handle_canceled_payment(event.data.object)
    end
  end

  def refund_payment(payment_intent_id:, amount: nil)
    return nil unless enabled?
    return nil unless ensure_stripe_configured

    refund_params = { payment_intent: payment_intent_id }
    refund_params[:amount] = (amount * 100).to_i if amount.present?

    refund = Stripe::Refund.create(refund_params)

    if refund.status == 'succeeded'
      @payment.mark_refunded
    end

    refund
  rescue Stripe::StripeError => e
    Rails.logger.error "Stripe Refund failed: #{e.message}"
    nil
  end

  def self.mock?
    return false if Rails.env.test? && ENV["ENABLE_STRIPE_MOCK"] != "1"
    return false if official_secret_key?

    ENV["STRIPE_MOCK_URL"].present?
  end

  def self.official_secret_key?
    secret = ENV["STRIPE_SECRET_KEY"].to_s
    secret.start_with?("sk_test_", "sk_live_")
  end

  def self.test_keys?
    publishable = get_publishable_key.to_s
    secret = get_secret_key.to_s
    publishable.start_with?("pk_test_") && secret.start_with?("sk_test_")
  end

  def self.live_keys?
    get_secret_key.to_s.start_with?("sk_live_")
  end

  def self.mode
    return :mock if mock?
    return :test if test_keys?
    return :live if live_keys?
    :off
  end

  def self.get_publishable_key
    load_settings[:stripe_publishable_key]
  end

  def self.get_secret_key
    load_settings[:stripe_secret_key]
  end

  def self.webhook_secret
    load_settings[:stripe_webhook_secret]
  end

  def self.keys_configured?
    get_secret_key.present? && get_publishable_key.present?
  end

  def self.load_settings
    appsetting = Appsetting.first
    publishable = env_or_credentials("STRIPE_PUBLISHABLE_KEY", :publishable_key)
    secret = env_or_credentials("STRIPE_SECRET_KEY", :secret_key)
    test = publishable.to_s.start_with?("pk_test_") && secret.to_s.start_with?("sk_test_")
    {
      payment_gateway_enabled: mock? || (publishable.present? && secret.present?) || appsetting&.PaymentGatewayEnabled == true,
      payment_test_mode: mock? || test || appsetting&.PaymentTestMode != false,
      stripe_publishable_key: publishable,
      stripe_secret_key: secret,
      stripe_webhook_secret: env_or_credentials("STRIPE_WEBHOOK_SECRET", :webhook_secret)
    }
  end

  def self.env_or_credentials(env_name, credential_key)
    ENV[env_name].presence || (mock? ? mock_default(env_name) : nil) || credentials_stripe(credential_key)
  end

  def self.mock_default(env_name)
    {
      "STRIPE_PUBLISHABLE_KEY" => "pk_test_123",
      "STRIPE_SECRET_KEY" => "sk_test_123",
      "STRIPE_WEBHOOK_SECRET" => "whsec_mock"
    }[env_name]
  end

  def self.credentials_stripe(key)
    Rails.application.credentials.dig(:stripe, key)
  rescue StandardError
    nil
  end

  private

  def load_settings
    self.class.load_settings
  end

  def ensure_stripe_configured
    key = @settings[:stripe_secret_key]
    return false if key.blank?

    Stripe.api_key = key
    true
  end

  def trigger_workflow_transition
    record = @payment.paymentable
    return unless record.respond_to?(:mark_paid!)

    record.reload
    record.with_lock do
      record.reload
      next unless record.payment_required? || record.approved?

      if record.may_mark_paid?
        record.mark_paid!
      else
        Rails.logger.warn "mark_paid blocked for #{record.class}##{record.id} (received=#{record.try(:payment_received?)})"
      end
    end
  rescue AASM::InvalidTransition => e
    Rails.logger.warn "Could not transition permit #{@payment.paymentable_id} to paid: #{e.message}"
  end

  def handle_successful_payment(intent)
    payment = Payment.find_by(stripe_payment_intent_id: intent.id)
    return unless payment

    payment.mark_completed(intent.id)
    record = payment.paymentable
    return unless record.respond_to?(:mark_paid!)
    return unless record.respond_to?(:payment_required?) ? record.payment_required? : true

    record.mark_paid!
  rescue AASM::InvalidTransition => e
    Rails.logger.warn "Could not mark #{record.class}##{record.id} paid: #{e.message}"
  end

  def handle_failed_payment(intent)
    payment = Payment.find_by(stripe_payment_intent_id: intent.id)
    return unless payment

    error_message = intent.last_payment_error&.message || 'Payment failed'
    payment.mark_failed(error_message)
  end

  def handle_canceled_payment(intent)
    payment = Payment.find_by(stripe_payment_intent_id: intent.id)
    return unless payment

    payment.mark_failed('Payment canceled')
  end
end
