require "rails_helper"

RSpec.describe "CI Enter Payment", type: :request do
  include Warden::Test::Helpers

  after { Warden.test_reset! }

  it "opens payment from a data-attribute button, not an inline onclick" do
    admin = create(:user, :admin)
    login_as admin, scope: :user
    ci = create(:certinspection, Date_Issued: nil, Date_Expires: nil, status: Certinspection.statuses[:payment_required])

    get certinspection_path(ci)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Enter Payment")
    expect(response.body).to include("payment-modal-btn")
    expect(response.body).to include('data-permit-type="Certinspection"')
    expect(response.body).to include(%(data-permit-id="#{ci.id}"))
    expect(response.body).not_to match(/onclick\s*=\s*["']showPaymentModal/)
    expect(response.body).not_to match(/id="submitPayment"[^>]*onclick/)
  end

  it "shows View Receipt instead of Enter Payment on a paid CI" do
    admin = create(:user, :admin)
    login_as admin, scope: :user
    ci = create(:certinspection, Date_Issued: Date.current, Payment_Date: Date.current)

    get certinspection_path(ci)
    expect(response.body).not_to include("Enter Payment")
    expect(response.body).to include("View Receipt")
    expect(response.body).to include(receipt_certinspection_path(ci, view: "PDF"))
  end

  it "looks up the CI fee for the payment modal" do
    admin = create(:user, :admin)
    login_as admin, scope: :user
    ci = create(:certinspection, Fee: 125)

    get lookup_payments_path, params: { type: "Certinspection", id: ci.id }
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body).to have_key("amount")
    expect(body).to have_key("summary")
    expect(body["amount"].to_f).to eq(125.0)
    expect(body["summary"]).to include("$125")
  end

  it "records cash using the amount on the CI even when no catalog fee is set" do
    CertificateFee.delete_all
    admin = create(:user, :admin)
    login_as admin, scope: :user
    ci = create(:certinspection, Fee: 100)

    post record_payment_payments_path, params: {
      paymentable_type: "Certinspection",
      paymentable_id: ci.id,
      payment_method: "cash",
      payment_date: Date.current,
      amount: 100
    }

    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["success"]).to be true
    expect(Payment.find(body["payment_id"]).amount.to_f).to eq(100)
    expect(ci.reload.status).to eq(Certinspection.statuses[:paid])
  end

  it "records the entered amount when the CI Fee is blank" do
    CertificateFee.delete_all
    admin = create(:user, :admin)
    login_as admin, scope: :user
    ci = create(:certinspection, Fee: 0)

    post record_payment_payments_path, params: {
      paymentable_type: "Certinspection",
      paymentable_id: ci.id,
      payment_method: "cash",
      payment_date: Date.current,
      amount: 100
    }

    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["success"]).to be true
    expect(Payment.find(body["payment_id"]).amount.to_f).to eq(100)
  end
end
