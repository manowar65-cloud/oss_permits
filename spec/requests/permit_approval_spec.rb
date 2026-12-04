require "rails_helper"

RSpec.describe "Staff permit approval", type: :request do
  include Warden::Test::Helpers

  let(:admin) { create(:user, :admin) }
  let(:permit) { create(:electric, status: 2, Permit: "APP4401", Description: "Ready to approve") }

  after { Warden.test_reset! }

  it "moves the permit to payment_required when staff chooses approved" do
    login_as admin, scope: :user

    patch update_status_permit_path(permit, Permit_Type: "Electric"), params: { status: "approved", reason: "Meets code" }

    expect(response).to redirect_to(permit_path(id: permit.id, Permit_Type: "Electric"))
    permit.reload
    expect(permit.status).to eq(8)
    expect(permit).to be_payment_required
  end
end
