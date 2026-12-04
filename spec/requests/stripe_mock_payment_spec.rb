require "rails_helper"

RSpec.describe "stripe-mock checkout", type: :request do
  let(:admin) { create(:user, :admin) }
  let(:permit) { create(:electric, status: 8, Fee: 50) }

  it "refuses confirm_mock when stripe-mock is not enabled" do
    login_as(admin, scope: :user)
    payment = create(:payment, paymentable: permit, amount: 50, payment_method: :online, status: :pending, user: admin)
    post confirm_mock_payment_path(payment)
    expect(response).to redirect_to(root_path)
  end

  it "shows Stripe test-card instructions when test keys are configured" do
    previous_pub = ENV["STRIPE_PUBLISHABLE_KEY"]
    previous_sec = ENV["STRIPE_SECRET_KEY"]
    previous_url = ENV["STRIPE_MOCK_URL"]
    ENV["STRIPE_PUBLISHABLE_KEY"] = "pk_test_free"
    ENV["STRIPE_SECRET_KEY"] = "sk_test_free"
    ENV.delete("STRIPE_MOCK_URL")
    create(:appsetting, PaymentGatewayEnabled: false) unless Appsetting.exists?
    login_as(admin, scope: :user)
    intent = double("Stripe::PaymentIntent", id: "pi_test", client_secret: "pi_test_secret")
    allow(Stripe::PaymentIntent).to receive(:create).and_return(intent)

    get new_payment_path(paymentable_type: "Electric", paymentable_id: permit.id)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Stripe test mode")
    expect(response.body).to include("4242 4242 4242 4242")
    expect(response.body).to include('id="pay-button"')
    expect(response.body).to include('type="button"')
    expect(response.body).to include("data-client-secret=")
    expect(response.body).to include("data-stripe-pk=")
    expect(response.body).to include("data-return-url=")
    expect(response.body).not_to include("initStripePay")
    checkout_js = Rails.root.join("app/assets/javascripts/payments.js").read
    expect(checkout_js).to include("confirmPayment")
    expect(checkout_js).to include("#pay-button")
  ensure
    previous_pub.nil? ? ENV.delete("STRIPE_PUBLISHABLE_KEY") : ENV["STRIPE_PUBLISHABLE_KEY"] = previous_pub
    previous_sec.nil? ? ENV.delete("STRIPE_SECRET_KEY") : ENV["STRIPE_SECRET_KEY"] = previous_sec
    previous_url.nil? ? ENV.delete("STRIPE_MOCK_URL") : ENV["STRIPE_MOCK_URL"] = previous_url
  end

  it "marks the payment completed when Stripe redirects back to the show page" do
    previous_pub = ENV["STRIPE_PUBLISHABLE_KEY"]
    previous_sec = ENV["STRIPE_SECRET_KEY"]
    ENV["STRIPE_PUBLISHABLE_KEY"] = "pk_test_free"
    ENV["STRIPE_SECRET_KEY"] = "sk_test_free"
    login_as(admin, scope: :user)
    payment = create(:payment, paymentable: permit, amount: 50, payment_method: :online, status: :pending, user: admin, stripe_payment_intent_id: "pi_back")
    intent = double("Stripe::PaymentIntent", id: "pi_back", status: "succeeded")
    allow(Stripe::PaymentIntent).to receive(:retrieve).with("pi_back").and_return(intent)

    get payment_path(payment, payment_intent: "pi_back", redirect_status: "succeeded")

    expect(response).to have_http_status(:ok)
    expect(payment.reload).to be_completed
  ensure
    previous_pub.nil? ? ENV.delete("STRIPE_PUBLISHABLE_KEY") : ENV["STRIPE_PUBLISHABLE_KEY"] = previous_pub
    previous_sec.nil? ? ENV.delete("STRIPE_SECRET_KEY") : ENV["STRIPE_SECRET_KEY"] = previous_sec
  end

  it "completes a pending payment when reopening it and Stripe already succeeded" do
    previous_pub = ENV["STRIPE_PUBLISHABLE_KEY"]
    previous_sec = ENV["STRIPE_SECRET_KEY"]
    ENV["STRIPE_PUBLISHABLE_KEY"] = "pk_test_free"
    ENV["STRIPE_SECRET_KEY"] = "sk_test_free"
    login_as(admin, scope: :user)
    payment = create(:payment, paymentable: permit, amount: 50, payment_method: :online, status: :pending, user: admin, stripe_payment_intent_id: "pi_reopen")
    intent = double("Stripe::PaymentIntent", id: "pi_reopen", status: "succeeded", client_secret: "secret")
    allow(Stripe::PaymentIntent).to receive(:retrieve).with("pi_reopen").and_return(intent)

    get payment_path(payment)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Payment Completed Successfully")
    expect(payment.reload).to be_completed
  ensure
    previous_pub.nil? ? ENV.delete("STRIPE_PUBLISHABLE_KEY") : ENV["STRIPE_PUBLISHABLE_KEY"] = previous_pub
    previous_sec.nil? ? ENV.delete("STRIPE_SECRET_KEY") : ENV["STRIPE_SECRET_KEY"] = previous_sec
  end

  it "offers continue payment when the Stripe intent is still unpaid" do
    previous_pub = ENV["STRIPE_PUBLISHABLE_KEY"]
    previous_sec = ENV["STRIPE_SECRET_KEY"]
    ENV["STRIPE_PUBLISHABLE_KEY"] = "pk_test_free"
    ENV["STRIPE_SECRET_KEY"] = "sk_test_free"
    login_as(admin, scope: :user)
    payment = create(:payment, paymentable: permit, amount: 50, payment_method: :online, status: :pending, user: admin, stripe_payment_intent_id: "pi_open")
    intent = double("Stripe::PaymentIntent", id: "pi_open", status: "requires_payment_method", client_secret: "secret")
    allow(Stripe::PaymentIntent).to receive(:retrieve).with("pi_open").and_return(intent)

    get payment_path(payment)

    expect(response).to have_http_status(:ok)
    expect(payment.reload).to be_pending
    expect(response.body).to include("Continue payment")
  ensure
    previous_pub.nil? ? ENV.delete("STRIPE_PUBLISHABLE_KEY") : ENV["STRIPE_PUBLISHABLE_KEY"] = previous_pub
    previous_sec.nil? ? ENV.delete("STRIPE_SECRET_KEY") : ENV["STRIPE_SECRET_KEY"] = previous_sec
  end

  it "completes a test payment when confirm_test_payment succeeds" do
    previous = ENV["STRIPE_MOCK_URL"]
    previous_flag = ENV["ENABLE_STRIPE_MOCK"]
    ENV["STRIPE_MOCK_URL"] = "http://127.0.0.1:12111"
    ENV["ENABLE_STRIPE_MOCK"] = "1"
    login_as(admin, scope: :user)
    payment = create(:payment, paymentable: permit, amount: 50, payment_method: :online, status: :pending, user: admin, stripe_payment_intent_id: "pi_mock")
    intent = double("Stripe::PaymentIntent", id: "pi_mock", status: "succeeded")
    allow_any_instance_of(StripePaymentService).to receive(:confirm_test_payment).and_return(intent)

    post confirm_mock_payment_path(payment)
    expect(response).to redirect_to(payment_path(payment))
  ensure
    previous.nil? ? ENV.delete("STRIPE_MOCK_URL") : ENV["STRIPE_MOCK_URL"] = previous
    previous_flag.nil? ? ENV.delete("ENABLE_STRIPE_MOCK") : ENV["ENABLE_STRIPE_MOCK"] = previous_flag
  end
end
