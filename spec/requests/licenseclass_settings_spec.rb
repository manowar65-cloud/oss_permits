require "rails_helper"

RSpec.describe "License class settings", type: :request do
  include Warden::Test::Helpers

  let(:admin) { create(:user, :admin) }
  let(:clerk) { create(:user, :clerk) }

  after { Warden.test_reset! }

  before { Licenseclass.seed_catalog! }

  it "lets an admin open the catalog and add a class" do
    login_as admin, scope: :user
    get settings_licenseclasses_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("License Classes")
    expect(response.body).to include("MP")

    post settings_licenseclasses_path, params: {
      licenseclass: { code: "xx", Name: "Extra Class", trade: "Electric", state: "MA", slot: "both", description: "Test add" }
    }
    expect(response).to redirect_to(settings_licenseclasses_path)
    row = Licenseclass.find_by(state: "MA", code: "XX")
    expect(row).to be_present
    expect(row.Name).to eq("Extra Class")
  end

  it "lets staff change the title of a class in use but not the code" do
    login_as admin, scope: :user
    create(:contractor, LicenseClass: "MP", LicenseNumber: "MP#{rand(10_000)}")
    row = Licenseclass.find_by(state: "MA", code: "MP")
    expect(row.in_use?).to be(true)

    patch settings_licenseclass_path(row), params: {
      licenseclass: { code: "QQ", Name: "Master Plumber (updated)", trade: "Building", state: "CT", slot: "applicant" }
    }
    expect(response).to redirect_to(settings_licenseclasses_path)
    row.reload
    expect(row.code).to eq("MP")
    expect(row.trade).to eq("Plumbing")
    expect(row.Name).to eq("Master Plumber (updated)")
  end

  it "refuses to delete a class that is in use" do
    login_as admin, scope: :user
    create(:contractor, LicenseClass: "JP", LicenseNumber: "JP#{rand(10_000)}")
    row = Licenseclass.find_by(state: "MA", code: "JP")

    delete settings_licenseclass_path(row)
    expect(response).to redirect_to(settings_licenseclasses_path)
    expect(flash[:alert]).to match(/used/)
    expect(Licenseclass.find_by(state: "MA", code: "JP")).to be_present
  end

  it "does not let a clerk manage license classes" do
    login_as clerk, scope: :user
    get settings_licenseclasses_path
    expect(response).to redirect_to(root_path)
  end
end
