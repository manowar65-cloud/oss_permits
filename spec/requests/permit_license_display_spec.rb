require "rails_helper"

RSpec.describe "Permit license class display (imported titles vs catalog codes)", type: :request do
  include Warden::Test::Helpers

  let(:admin) { create(:user, :admin) }
  let!(:setting) { create(:appsetting) }

  after { Warden.test_reset! }

  before do
    Licenseclass.seed_catalog!
    login_as admin, scope: :user
  end

  it "selects MP for a plumbing permit stored as Master Plumber and lists the plumber" do
    plumber = create(:contractor, Name: "Pat Pipe", LicenseNumber: (300_000 + rand(9_999)).to_s, LicenseClass: "MP", LicenseType: "Plumbing")
    permit = create(:plumbing, Plumber_License_Number: plumber.LicenseNumber, Plumber_License_Type: "Master Plumber")

    get permit_path(permit, Permit_Type: "Plumbing")
    expect(response).to have_http_status(:ok)

    select = response.body[%r{<select[^>]*name="plumbing\[Plumber_License_Type\]".*?</select>}m]
    expect(select).to match(/value="MP"[^>]*selected|selected[^>]*value="MP"/)
    expect(response.body).to include("Pat Pipe")
    expect(plumber.reload.LicenseClass).to eq("MP")
  end

  it "selects A for an electric applicant stored as Master Electrician" do
    electrician = create(:contractor, Name: "Erin Sparks", LicenseNumber: (400_000 + rand(9_999)).to_s, LicenseClass: "A", LicenseType: "Electric")
    permit = create(:electric, License_Number: electrician.LicenseNumber, License_Class: "Master Electrician")

    get permit_path(permit, Permit_Type: "Electric")
    expect(response).to have_http_status(:ok)

    select = response.body[%r{<select[^>]*name="electric\[License_Class\]".*?</select>}m]
    expect(select).to match(/value="A"[^>]*selected|selected[^>]*value="A"/)
    expect(response.body).to include("Erin Sparks")
  end

  it "keeps NoLicense visible on an electric permit instead of a blank class" do
    permit = create(:electric, License_Number: 40001, License_Class: "NoLicense")

    get permit_path(permit, Permit_Type: "Electric")
    expect(response).to have_http_status(:ok)

    select = response.body[%r{<select[^>]*name="electric\[License_Class\]".*?</select>}m]
    expect(select).to include("NoLicense")
    expect(select).to match(/value="NoLicense"[^>]*selected|selected[^>]*value="NoLicense"/)
  end

  it "shows building CS and architect contractor cards from stored numbers" do
    cs = create(:contractor, Name: "Casey Super", LicenseNumber: "71234", LicenseClass: "CS", LicenseType: "Building")
    ar = create(:contractor, Name: "Aria Design", LicenseNumber: (600_000 + rand(9_999)).to_s, LicenseClass: "AR", LicenseType: "Building")
    permit = create(:building, Contractor_License: "071234", Architect_License: ar.LicenseNumber)

    get permit_path(permit, Permit_Type: "Building")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Casey Super")
    expect(response.body).to include("Aria Design")

    select = response.body[%r{<select[^>]*name="building\[License_Class\]".*?</select>}m]
    expect(select).to match(/value="CS"[^>]*selected|selected[^>]*value="CS"/)
    expect(cs).to be_present
    expect(ar).to be_present
  end

  it "saves a posted plumbing title as MP and refuses a number without a class" do
    permit = create(:plumbing, Plumber_License_Number: 55_001, Plumber_License_Type: "Master Plumber")
    expect(permit.reload.Plumber_License_Type).to eq("MP")

    blank = build(:plumbing, Plumber_License_Number: 55_002, Plumber_License_Type: "")
    expect(blank).not_to be_valid
    expect(blank.errors[:Plumber_License_Type]).to be_present
  end

  it "saves a posted electric title as A and refuses a number without a class" do
    permit = create(:electric, License_Number: 66_001, License_Class: "Master Electrician")
    expect(permit.reload.License_Class).to eq("A")

    blank = build(:electric, License_Number: 66_002, License_Class: "")
    expect(blank).not_to be_valid
    expect(blank.errors[:License_Class]).to be_present
  end
end
