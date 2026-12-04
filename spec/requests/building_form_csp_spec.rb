require "rails_helper"

RSpec.describe "Building form CSP", type: :request do
  let(:admin) { create(:user, :admin) }

  before do
    create(:appsetting)
    create(:usegroup, usegroup: "R-3")
    login_as(admin, scope: :user)
  end

  it "has no inline getfee/getfire handlers on the new building form" do
    parcel = create(:assessor)
    get new_permit_path(Permit_Type: "Building", parcel: parcel.ACCOUNT_NO)
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to match(/onkeyup\s*=\s*["']getfee/i)
    expect(response.body).not_to match(/onchange\s*=\s*["']getfee/i)
    expect(response.body).not_to match(/onclick\s*=\s*["']getfire/i)
    expect(response.body).to include("js-building-fee")
    expect(response.body).to include("js-building-fire")
    expect(response.body).to include("permits_building_form")
  end
end
