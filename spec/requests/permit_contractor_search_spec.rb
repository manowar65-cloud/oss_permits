require "rails_helper"

RSpec.describe "Staff contractor search on permits", type: :request do
  include Warden::Test::Helpers

  let(:admin) { create(:user, :admin) }
  let!(:setting) { create(:appsetting) }
  let!(:parcel) { create(:assessor) }

  after { Warden.test_reset! }

  before { login_as admin, scope: :user }

  it "opens Search Licensee as a contractor popup that asks for a select slot" do
    get new_permit_path(Permit_Type: "Electric", parcel: parcel.ACCOUNT_NO)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Search Licensee")
    expect(response.body).to match(/contractor_popup/)
    expect(response.body).to include("select=applicant")

    get new_permit_path(Permit_Type: "Plumbing", parcel: parcel.ACCOUNT_NO)
    expect(response.body).to include("select=plumber")

    get new_permit_path(Permit_Type: "Building", parcel: parcel.ACCOUNT_NO)
    expect(response.body).to include("select=building")
  end

  it "shows a Select control on the contractor index when staff search from a permit" do
    Licenseclass.seed_catalog!
    create(:contractor, Name: "Erin Sparks", LicenseNumber: "SEL#{SecureRandom.hex(3)}", LicenseClass: "A")
    get contractors_path(select: "applicant")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("js-select-contractor")
    expect(response.body).to include('data-slot="applicant"')
    expect(response.body).to include('data-class="A"')
    expect(response.body).to include("hidden")
    expect(response.body).to include('name="select"')
  end

  it "does not show Select on the normal contractor index" do
    create(:contractor, Name: "Erin Sparks", LicenseNumber: "IDX#{SecureRandom.hex(3)}", LicenseClass: "A")
    get contractors_path
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("js-select-contractor")
  end

  it "lists only electricians when searching from an electric permit" do
    Licenseclass.seed_catalog!
    create(:contractor, Name: "Erin Electric", LicenseNumber: "EL#{SecureRandom.hex(3)}", LicenseClass: "A", LicenseType: "Electric")
    create(:contractor, Name: "Quinn Plumber", LicenseNumber: "PL#{SecureRandom.hex(3)}", LicenseClass: "MP", LicenseType: "Plumbing")
    create(:contractor, Name: "Sam Builder", LicenseNumber: "BL#{SecureRandom.hex(3)}", LicenseClass: "CS", LicenseType: "Building")

    get contractors_path(select: "applicant")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Erin Electric")
    expect(response.body).not_to include("Quinn Plumber")
    expect(response.body).not_to include("Sam Builder")
  end

  it "lists only plumbers and gas fitters when searching from a plumbing permit" do
    Licenseclass.seed_catalog!
    create(:contractor, Name: "Erin Electric", LicenseNumber: "EL#{SecureRandom.hex(3)}", LicenseClass: "A", LicenseType: "Electric")
    create(:contractor, Name: "Quinn Plumber", LicenseNumber: "PL#{SecureRandom.hex(3)}", LicenseClass: "MP", LicenseType: "Plumbing")

    get contractors_path(select: "plumber")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Quinn Plumber")
    expect(response.body).not_to include("Erin Electric")
  end

  it "lists only building contractors when searching from a building permit" do
    Licenseclass.seed_catalog!
    create(:contractor, Name: "Erin Electric", LicenseNumber: "EL#{SecureRandom.hex(3)}", LicenseClass: "A", LicenseType: "Electric")
    create(:contractor, Name: "Sam Builder", LicenseNumber: "BL#{SecureRandom.hex(3)}", LicenseClass: "CS", LicenseType: "Building")

    get contractors_path(select: "building")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Sam Builder")
    expect(response.body).not_to include("Erin Electric")
  end

  it "shows license class and number on the contractor index and a single search row" do
    Licenseclass.seed_catalog!
    create(:contractor, Name: "Pat Listed", LicenseNumber: "LS#{SecureRandom.hex(3)}", LicenseClass: "A", Firm: "Listed Electric")
    get contractors_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("License")
    expect(response.body).to include("Pat Listed")
    expect(response.body).to include("search_by")
    expect(response.body).to include("portal-search-row")
    expect(response.body).not_to include('id="rounded_tab"')
  end

  it "opens contractor search in its own window even when the permit is already a popup" do
    js = Rails.root.join("app/assets/javascripts/application.js").read
    handler = js[/\.contractor_popup[\s\S]*?\.permit_popup/]
    expect(handler).to include("contractor_window")
    expect(handler).to include("openPopup")
    expect(handler).not_to match(/if\s*\(\s*window\.opener\s*\)\s*\{\s*window\.location\.href/)
    expect(js).to include("applyContractorToPermit")
    expect(js).to include("electric_License_Number")
    expect(js).to include("plumbing_Plumber_License_Number")
    expect(js).to include("building_Contractor_License")
  end

  it "closes a popup on Home without sending the opener to the dashboard" do
    js = Rails.root.join("app/assets/javascripts/application.js").read
    home = js[/Handle Home button[\s\S]*?^\}\);/m]
    expect(home).to include("home-link")
    expect(home).to include("window.close")
    expect(home).not_to include("window.opener.location")
  end

  it "lets an electric inspector open the new contractor form" do
    inspector = create(:user, :electric_inspector)
    login_as inspector, scope: :user

    get contractors_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Add Contractor")
    expect(response.body).to include(new_contractor_path)
    expect(response.body).to include("contractor_popup")

    get new_contractor_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("New Contractor")
    expect(response.body).to include("License Class")
  end
end
