require "rails_helper"

RSpec.describe "stripe-mock PaymentIntent", type: :service do
  def mock_up?
    url = ENV.fetch("STRIPE_MOCK_URL", "http://127.0.0.1:12111")
    uri = URI.parse(url)
    TCPSocket.new(uri.host, uri.port).close
    true
  rescue StandardError
    false
  end

  around do |example|
    skip "stripe-mock is not running (bin/stripe-mock up)" unless mock_up?

    previous_env = ENV["STRIPE_MOCK_URL"]
    previous_flag = ENV["ENABLE_STRIPE_MOCK"]
    previous_base = Stripe.api_base
    ENV["STRIPE_MOCK_URL"] = "http://127.0.0.1:12111"
    ENV["ENABLE_STRIPE_MOCK"] = "1"
    Stripe.api_base = "http://127.0.0.1:12111"
    example.run
  ensure
    Stripe.api_base = previous_base if defined?(previous_base)
    previous_env.nil? ? ENV.delete("STRIPE_MOCK_URL") : ENV["STRIPE_MOCK_URL"] = previous_env
    previous_flag.nil? ? ENV.delete("ENABLE_STRIPE_MOCK") : ENV["ENABLE_STRIPE_MOCK"] = previous_flag
  end

  it "creates and confirms a payment against stripe-mock" do
    Appsetting.delete_all
    payment = create(:payment, amount: 25.00, payment_method: :online, status: :pending)
    service = StripePaymentService.new(payment)

    intent = service.create_payment_intent
    expect(intent).to be_present
    expect(payment.reload.stripe_payment_intent_id).to be_present

    confirmed = service.confirm_test_payment
    expect(confirmed).to be_present
    expect(confirmed.status).to eq("succeeded")
    expect(payment.reload.status).to eq("completed")
  end
end

RSpec.describe StripePaymentService, "permit status after payment" do
  it "moves a payment_required permit to paid or issued" do
    permit = create(:electric, status: 8, Approval: true, Fee: 50)
    user = create(:user)
    payment = create(:payment, paymentable: permit, amount: 50, status: :completed, user: user)
    described_class.new(payment).send(:trigger_workflow_transition)
    expect(permit.reload.read_status).to eq(10)
  end

  it "process_completed_payments advances stuck payment_required permits" do
    permit = create(:electric, status: 8, Approval: true, Fee: 50)
    create(:payment, paymentable: permit, amount: 50, status: :completed, user: create(:user))
    processed = described_class.process_completed_payments
    expect(processed.map(&:paymentable_id)).to include(permit.id)
    expect(permit.reload.read_status).to eq(10)
  end
end
