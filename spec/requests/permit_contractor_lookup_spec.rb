require "rails_helper"

RSpec.describe "Permit contractor lookup and fees", type: :request do
  include Warden::Test::Helpers

  let(:admin) { create(:user, :admin) }
  let!(:setting) { create(:appsetting, ElectricMultiplier: 3, ElectricRMinimum: 25, ElectricCMinimum: 50) }
  let!(:parcel) { create(:assessor) }
  let!(:electrician) do
    create(
      :contractor,
      Name: "Erin Sparks",
      LicenseNumber: "LKUP#{SecureRandom.hex(3)}",
      LicenseClass: "A"
    )
  end

  after { Warden.test_reset! }

  before { login_as admin, scope: :user }

  it "looks up HIC from /permits/hic_update as a snippet, not a full page" do
    Licenseclass.seed_catalog!
    hic = create(
      :contractor,
      Name: "Pat Homeimprove",
      LicenseNumber: "HIC#{SecureRandom.hex(2)}",
      LicenseClass: "HIC"
    )

    get "/permits/hic_update", params: { building: { HIC: hic.LicenseNumber } }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Pat Homeimprove")
    expect(response.body).not_to include("Permits Management System")

    js = File.read(Rails.root.join("app/assets/javascripts/application.js"))
    expect(js).to include('"/permits/hic_update"')
    expect(js).not_to include("/permits/\" + permitId + \"/hic_update")
  end

  it "returns an empty snippet for a blank HIC lookup" do
    get "/permits/hic_update", params: { building: { HIC: "" } }
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Permits Management System")
  end

  it "returns contractor HTML from /permits/contractor_update for class plus number (A 28939)" do
    get "/permits/contractor_update", params: {
      electric: { License_Number: electrician.LicenseNumber, License_Class: "A" }
    }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Erin Sparks")
  end

  it "finds a plumber by MP class plus number and not by number alone" do
    plumber = create(
      :contractor,
      Name: "Quinn Pipe",
      LicenseNumber: "PLU#{SecureRandom.hex(2)}",
      LicenseClass: "MP"
    )

    get "/permits/contractor_update3", params: {
      plumbing: { Plumber_License_Number: plumber.LicenseNumber, Plumber_License_Type: "MP" }
    }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Quinn Pipe")

    get "/permits/contractor_update3", params: {
      plumbing: { Plumber_License_Number: plumber.LicenseNumber, Plumber_License_Type: "" }
    }
    expect(response.body).not_to include("Quinn Pipe")
  end

  it "finds a building contractor by CS class plus number" do
    builder = create(
      :contractor,
      Name: "Sam Studs",
      LicenseNumber: "BLD#{SecureRandom.hex(2)}",
      LicenseClass: "CS"
    )

    get "/permits/contractor_update", params: {
      building: { Contractor_License: builder.LicenseNumber, License_Class: "CS" }
    }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Sam Studs")

    get "/permits/contractor_update", params: {
      building: { Contractor_License: builder.LicenseNumber, License_Class: "" }
    }
    expect(response.body).not_to include("Sam Studs")
  end

  it "matches a CS number with leading zeros from the building permit" do
    builder = create(
      :contractor,
      Name: "Zero Pad",
      LicenseNumber: "80444",
      LicenseClass: "CS"
    )

    get "/permits/contractor_update", params: {
      building: { Contractor_License: "080444", License_Class: "CS" }
    }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Zero Pad")
    expect(builder.LicenseNumber).to eq("80444")
  end

  it "lets a signed-in contractor look up by class plus number" do
    logout :user
    login_as electrician, scope: :contractor
    get "/contractors/lookup", params: {
      license_number: electrician.LicenseNumber,
      license_class: "A"
    }, as: :json

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["found"]).to be(true)
    expect(response.parsed_body.dig("contractor", "name")).to eq("Erin Sparks")
  end

  it "does not list a contractor from contractor_update without a license class" do
    get "/permits/contractor_update", params: {
      electric: { License_Number: electrician.LicenseNumber, License_Class: "" }
    }

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Erin Sparks")
  end

  it "does not return a master electrician when looking up the same number as class E" do
    get "/permits/contractor_update", params: {
      electric: { License_Number: electrician.LicenseNumber, License_Class: "E" }
    }

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Erin Sparks")
  end

  it "returns an empty 200 when no contractor matches" do
    get "/permits/contractor_update", params: {
      electric: { License_Number: "NOPE999", License_Class: "A" }
    }

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("undefined")
  end

  it "returns an empty 200 for licensee lookup with a blank number" do
    get "/permits/contractor_update2", params: {
      electric: { License_Number_Two: "", License_Class_Two: "E" }
    }

    expect(response).to have_http_status(:ok)
  end

  it "loads electric fee JS and does not pop an alert on contractor lookup failure" do
    get new_permit_path(Permit_Type: "Electric", parcel: parcel.ACCOUNT_NO)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("permits_electric_form")
    expect(response.body).to include("electric_Estimated_Value")
    expect(response.body).to include("electric_Fee")
    expect(File.read(Rails.root.join("app/assets/javascripts/application.js"))).not_to include(
      'alert("Error loading contractor data.")'
    )
  end

  it "loads plumbing fee JS bound to the job-cost field, not a CSP-blocked onchange" do
    get new_permit_path(Permit_Type: "Plumbing", parcel: parcel.ACCOUNT_NO)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("permits_plumbing_form")
    expect(response.body).to include("js-plumbing-fee")
    expect(response.body).not_to match(/onchange\s*=\s*["']calculatePlumbingFee/i)
  end

  it "lists license class codes and titles on the electric permit and contractor forms" do
    Licenseclass.seed_catalog!
    get new_permit_path(Permit_Type: "Electric", parcel: parcel.ACCOUNT_NO)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("A — Master Electrician")
    expect(response.body).to include('value="A"')
    expect(response.body).not_to match(/name="electric\[License_Class\]"[^>]*>[\s\S]*value="Master Electrician"/)
    expect(response.body).to include("E — Journeyman Electrician")
    expect(response.body).to include("A1 — Electrical Business")
    expect(response.body).to include("electric_Business_License_Number")

    applicant = response.body[/<select[^>]*name="electric\[License_Class\]".*?<\/select>/m]
    expect(applicant).to include("A — Master Electrician")
    expect(applicant).not_to include("A1 — Electrical Business")

    get new_contractor_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("A — Master Electrician")
    expect(response.body).to include("Business license")
    expect(response.body).to include("A1 — Electrical Business")
  end

  it "finds a master by A1 business number and copies A1 onto the permit" do
    electrician.update!(BusinessLicenseClass: "A1", BusinessLicenseNumber: "BIZ#{electrician.LicenseNumber}")
    expect(Contractor.find_for_permit_lookup(electrician.BusinessLicenseNumber, "A1")).to eq(electrician)

    get "/permits/contractor_update", params: {
      electric: { License_Number: electrician.LicenseNumber, License_Class: "A" }
    }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Erin Sparks")
    expect(response.body).to include("A1")
  end
end
