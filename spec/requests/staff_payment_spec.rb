require "rails_helper"

RSpec.describe "Staff cash and check payments", type: :request do
  include Warden::Test::Helpers

  let(:clerk) { create(:user, :clerk) }
  let(:contractor) do
    create(:contractor, :online_access, LicenseClass: "Master Electrician", LicenseNumber: rand(310_000..319_999).to_s)
  end
  let(:due) do
    create(
      :electric,
      Permit: "APP#{rand(1000..9999)}",
      status: 8,
      Fee: 125,
      License_Number: contractor.LicenseNumber,
      License_Class: contractor.LicenseClass
    )
  end
  let(:draft) do
    create(
      :electric,
      Permit: "APP#{rand(1000..9999)}",
      status: 0,
      Fee: 125,
      License_Number: contractor.LicenseNumber,
      License_Class: contractor.LicenseClass
    )
  end

  after { Warden.test_reset! }

  def record_cash(record, method: "cash")
    post record_payment_payments_path, params: {
      paymentable_type: record.class.name,
      paymentable_id: record.id,
      payment_method: method,
      payment_date: Date.current,
      amount: 1
    }
  end

  it "records cash at the FeeService amount and advances a payment-required permit" do
    login_as clerk, scope: :user
    expect { record_cash(due) }.to change(Payment, :count).by(1)
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["success"]).to be true

    payment = Payment.find(body["payment_id"])
    expect(payment).to be_completed
    expect(payment.payment_method).to eq("cash")
    expect(payment.amount.to_f).to eq(125)

    due.reload
    expect(due.status).to be_in([9, 10])
    expect(due.paid? || due.issued?).to be true
  end

  it "records a check the same way" do
    login_as clerk, scope: :user
    record_cash(due, method: "check")
    expect(response).to have_http_status(:ok)
    expect(Payment.order(:id).last.payment_method).to eq("check")
    expect(due.reload.paid? || due.issued?).to be true
  end

  it "refuses cash on a permit that is not payment-required" do
    login_as clerk, scope: :user
    expect { record_cash(draft) }.not_to change(Payment, :count)
    expect(response).to have_http_status(:unprocessable_entity)
    expect(JSON.parse(response.body)["success"]).to be false
    expect(draft.reload.status).to eq(0)
  end

  it "refuses a second completed payment on the same permit" do
    login_as clerk, scope: :user
    record_cash(due)
    expect(response).to have_http_status(:ok)
    expect { record_cash(due) }.not_to change(Payment.completed, :count)
    expect(response).to have_http_status(:unprocessable_entity)
    expect(JSON.parse(response.body)["success"]).to be false
  end

  it "does not let a contractor open checkout unless the permit is theirs and payment-required" do
    login_as contractor, scope: :contractor
    get new_payment_path(paymentable_type: "Electric", paymentable_id: draft.id)
    expect(response).to redirect_to(permit_path(draft, Permit_Type: "Electric"))

    get new_payment_path(paymentable_type: "Electric", paymentable_id: due.id)
    expect(response).to have_http_status(:ok).or be_redirect
    expect(response).not_to redirect_to(permit_path(due, Permit_Type: "Electric"))
  end
end
