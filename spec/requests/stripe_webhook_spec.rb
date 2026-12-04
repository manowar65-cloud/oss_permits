require "rails_helper"

RSpec.describe "Stripe webhook", type: :request do
  it "does not render Stripe key fields on the settings form" do
    create(:appsetting, id: 1) unless Appsetting.exists?(1)
    login_as(create(:user, :admin), scope: :user)
    get edit_appsetting_path(1)
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include('name="appsetting[StripeSecretKey]"')
    expect(response.body).not_to include('name="appsetting[StripePublishableKey]"')
    expect(response.body).to include("STRIPE_SECRET_KEY")
  end

  it "rejects a payload when the signature cannot be verified" do
    post webhook_payments_path, params: { id: "evt_x" }.to_json, headers: {
      "CONTENT_TYPE" => "application/json",
      "HTTP_STRIPE_SIGNATURE" => "t=1,v1=bad"
    }
    expect(response).to have_http_status(:bad_request)
  end

  it "does not include Stripe secrets on a receipt page" do
    admin = create(:user, :admin)
    permit = create(:electric, status: 10, Fee: 40)
    payment = create(:payment, :completed, paymentable: permit, amount: 40, user: admin)
    login_as admin, scope: :user
    get payment_path(payment)
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("sk_live_")
    expect(response.body).not_to include("sk_test_")
    expect(response.body).not_to include("whsec_")
  end

  it "marks the payment paid and issues the permit, and a replay does not pay twice" do
    create(:appsetting, PaymentGatewayEnabled: true) unless Appsetting.exists?
    Appsetting.first.update_column(:PaymentGatewayEnabled, true) if Appsetting.first
    permit = create(:electric, Permit: "APP8801", status: 8, Fee: 60, Approval: true)
    payment = create(:payment, :online, paymentable: permit, amount: 60, status: :pending)
    intent = double("Stripe::PaymentIntent", id: payment.stripe_payment_intent_id, status: "succeeded")
    event = double("Stripe::Event", type: "payment_intent.succeeded", data: double(object: intent))
    allow(Stripe::Webhook).to receive(:construct_event).and_return(event)

    2.times do
      post webhook_payments_path, params: "{}", headers: {
        "CONTENT_TYPE" => "application/json",
        "HTTP_STRIPE_SIGNATURE" => "t=1,v1=ok"
      }
      expect(response).to have_http_status(:ok)
    end

    expect(Payment.completed.where(paymentable: permit).count).to eq(1)
    permit.reload
    expect(permit.paid? || permit.issued?).to be true
    expect(permit.Permit).not_to include("APP") if permit.issued?
  end

  it "handles a constructed event without a Stripe account" do
    payment = create(:payment, stripe_payment_intent_id: "pi_hook")
    intent = double("Stripe::PaymentIntent", id: "pi_hook", status: "succeeded")
    event = double("Stripe::Event", type: "payment_intent.succeeded", data: double(object: intent))

    allow(Stripe::Webhook).to receive(:construct_event).and_return(event)
    allow_any_instance_of(StripePaymentService).to receive(:handle_webhook_event)

    post webhook_payments_path, params: "{}", headers: {
      "CONTENT_TYPE" => "application/json",
      "HTTP_STRIPE_SIGNATURE" => "t=1,v1=ok"
    }

    expect(response).to have_http_status(:ok)
    expect(Stripe::Webhook).to have_received(:construct_event)
  end
end
