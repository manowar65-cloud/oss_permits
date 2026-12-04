require "rails_helper"

RSpec.describe "Permit puller snapshot", type: :request do
  include Warden::Test::Helpers

  let(:admin) { create(:user, :admin) }
  let!(:setting) { create(:appsetting) }
  let(:parcel) { create(:assessor, OWNER_NAME_1: "Original Owner") }

  after { Warden.test_reset! }

  it "keeps the submitted owner and contractor after the contractor firm name changes" do
    contractor = create(
      :contractor,
      :online_access,
      Name: "Pat Pipe",
      Firm: "Pipe Co",
      LicenseNumber: (310_000 + rand(9_999)).to_s,
      LicenseClass: "MP",
      LicenseType: "Plumbing"
    )
    permit = create(
      :plumbing,
      status: 0,
      Owner: "Original Owner",
      Parcel: parcel.ACCOUNT_NO,
      Plumber_License_Number: contractor.LicenseNumber,
      Plumber_License_Type: "MP"
    )

    login_as contractor, scope: :contractor
    patch update_status_permit_path(permit, Permit_Type: "Plumbing"), params: { status: "submitted", reason: "submit" }
    expect(permit.reload.status).to eq(1)
    expect(permit.puller_snapshot).to be_present
    expect(JSON.parse(permit.puller_snapshot).dig("contractor", "firm")).to eq("Pipe Co")
    expect(JSON.parse(permit.puller_snapshot)["owner_name"]).to eq("Original Owner")

    contractor.update!(Firm: "New Company LLC")
    parcel.update_column(:OWNER_NAME_1, "New Parcel Owner") if parcel.respond_to?(:OWNER_NAME_1)

    logout :contractor
    login_as admin, scope: :user
    get permit_path(permit, Permit_Type: "Plumbing")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Pipe Co")
    expect(response.body).not_to include("New Company LLC")
    expect(response.body).to include("Original Owner")
    expect(response.body).not_to include("New Parcel Owner")

    patch permit_path(permit, Permit_Type: "Plumbing"), params: {
      plumbing: { Owner: "Hacker Buyer", Plumber_License_Number: "99999" }
    }
    permit.reload
    expect(permit.Owner).to eq("Original Owner")
    expect(permit.Plumber_License_Number.to_s).to eq(contractor.LicenseNumber.to_s)
  end
end
