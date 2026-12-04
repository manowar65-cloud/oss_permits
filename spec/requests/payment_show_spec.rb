require "rails_helper"

RSpec.describe "Payment show", type: :request do
  let(:admin) { create(:user, :admin) }
  let(:permit) { create(:electric, status: 8, Fee: 50) }
  let(:payment) do
    create(:payment, paymentable: permit, amount: 50, payment_method: :online, status: :completed, user: admin)
  end

  it "renders the payment and a back link that does not use electric_path" do
    login_as(admin, scope: :user)
    get payment_path(payment)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Back to Permit")
    expect(response.body).to include(permit_path(permit, Permit_Type: "Electric"))
    expect(response.body).not_to include("electric_path")
  end

  it "lets the owning contractor download the receipt without a staff login" do
    contractor = create(:contractor, :online_access, LicenseClass: "Master Electrician", LicenseNumber: "77889")
    own_permit = create(:electric, status: 10, Fee: 50, License_Number: "77889", License_Class: "Master Electrician")
    own_payment = create(
      :payment,
      paymentable: own_permit,
      amount: 50,
      payment_method: :online,
      status: :completed,
      contractor: contractor
    )

    login_as(contractor, scope: :contractor)
    get receipt_payment_path(own_payment, format: :pdf)
    expect(response).not_to redirect_to(new_user_session_path)
    expect(response).not_to redirect_to(new_contractor_session_path)
    expect(response).to have_http_status(:ok)
  end

  it "shows payment history and a receipt download on the permit for the owning contractor" do
    contractor = create(:contractor, :online_access, LicenseClass: "Master Electrician", LicenseNumber: "77890")
    own_permit = create(:electric, status: 10, Fee: 50, License_Number: "77890", License_Class: "Master Electrician")
    own_payment = create(
      :payment,
      paymentable: own_permit,
      amount: 50,
      payment_method: :online,
      status: :completed,
      contractor: contractor,
      stripe_payment_intent_id: "pi_hist_1"
    )

    login_as(contractor, scope: :contractor)
    get permit_path(own_permit, Permit_Type: "Electric")

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Payment History")
    expect(response.body).to include(own_payment.payment_number)
    expect(response.body).to include("Online")
    expect(response.body).to include("Download Receipt")
    expect(response.body).to include(receipt_payment_path(own_payment))
    expect(response.body).to include("receipt_popup")
    expect(response.body).not_to include(receipt_permit_path(own_permit, Permit_Type: "Electric"))
  end

  it "shows View Receipt and not Enter Payment on an issued electric with no Payment row" do
    create(:appsetting) unless Appsetting.exists?
    issued = create(:electric, Permit: "E#{rand(10_000..99_999)}", status: 10, Fee: 54, Payment_Date: nil)
    login_as(admin, scope: :user)
    get permit_path(issued, Permit_Type: "Electric")

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Enter Payment")
    expect(response.body).to include("View Receipt")
    expect(response.body).to include(electric_receipt_permit_path(issued))
    expect(response.body).to include(">Paid<")

    get electric_receipt_permit_path(issued)
    expect(response).to have_http_status(:ok)
    expect(response.body[0, 4]).to eq("%PDF")
  end

  it "shows View Receipt on a paid building and plumbing with only Payment_Date" do
    create(:appsetting) unless Appsetting.exists?
    building = create(:building, Permit: "B#{rand(10_000..99_999)}", status: 10, Payment_Date: Date.current, Fee: 200)
    plumbing = create(:plumbing, Permit: "P#{rand(10_000..99_999)}", status: 10, Payment_Date: Date.current, Permit_Type: "Plumbing")
    login_as(admin, scope: :user)

    get permit_path(building, Permit_Type: "Building")
    expect(response.body).not_to include("Enter Payment")
    expect(response.body).to include("View Receipt")
    expect(response.body).to include(building_receipt_permit_path(building))

    get permit_path(plumbing, Permit_Type: "Plumbing")
    expect(response.body).not_to include("Enter Payment")
    expect(response.body).to include("View Receipt")
    expect(response.body).to include(plumbing_receipt_permit_path(plumbing))
  end

  it "keeps Enter Payment on a payment-required permit with no payment" do
    due = create(:electric, Permit: "APP#{rand(1000..9999)}", status: 8, Fee: 50, Payment_Date: nil)
    login_as(admin, scope: :user)
    get permit_path(due, Permit_Type: "Electric")

    expect(response.body).to include("Enter Payment")
    expect(response.body).not_to include("View Receipt")
  end

  it "does not show Download Receipt on an unpaid permit with no receipt" do
    unpaid = create(:electric, status: 8, Fee: 50)
    login_as(admin, scope: :user)
    get permit_path(unpaid, Permit_Type: "Electric")

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Download Receipt")
    expect(response.body).not_to include("View Receipt")
    expect(response.body).not_to include(receipt_permit_path(unpaid, Permit_Type: "Electric"))
  end

  it "opens the paid receipt in a page with close and back-to-permit" do
    login_as(admin, scope: :user)
    get receipt_payment_path(payment)

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to include("html")
    expect(response.body).to include("Close window")
    expect(response.body).to include("js-close-window")
    expect(response.body).to include("Back to permit")
    expect(response.body).to include(permit_path(permit, Permit_Type: "Electric"))
    expect(response.body).to include(receipt_payment_path(payment, format: :pdf))
  end
end
