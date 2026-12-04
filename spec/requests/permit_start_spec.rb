require "rails_helper"

RSpec.describe "New permits start from a parcel or building permit", type: :request do
  include Warden::Test::Helpers

  let(:admin) { create(:user, :admin) }
  let!(:setting) { create(:appsetting) }
  let!(:parcel) { create(:assessor) }

  after { Warden.test_reset! }

  before { login_as admin, scope: :user }

  it "sends a typeless or parcel-less new permit to parcel search" do
    get new_permit_path
    expect(response).to redirect_to(assessors_path)
    expect(flash[:alert]).to match(/parcel or a building permit/i)

    get new_permit_path(Permit_Type: "Electric")
    expect(response).to redirect_to(assessors_path)
  end

  it "does not start a building permit from another building permit" do
    building = create(:building)
    get new_permit_path(Permit_Type: "Building", BldPermit: building.id)
    expect(response).to redirect_to(assessors_path)
    expect(flash[:alert]).to match(/building permit from a parcel/i)
  end

  it "opens a new building permit from a parcel" do
    get new_permit_path(Permit_Type: "Building", parcel: parcel.ACCOUNT_NO)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("New Building Permit")
    expect(response.body).to include(parcel.ACCOUNT_NO)
  end

  it "fills building owner mailing fields from the parcel" do
    parcel.update!(
      OWNER_NAME_1: "Erin Sparks",
      OWNER_NAME_2: "Chris Sparks",
      MAILING_STREET_NUMBER: "24",
      MAILING_STREET_NAME: "Lenox Rd",
      MAILING_ADDRESS_1: "Attn Office",
      CITY: "Peabody",
      STATE_OR_COUNTRY: "MA",
      ZIP_CODE: "01960"
    )

    get new_permit_path(Permit_Type: "Building", parcel: parcel.ACCOUNT_NO)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Erin Sparks Chris Sparks")
    expect(response.body).to include('name="building[Owner_Street_Number]"')
    expect(response.body).to include('value="24"')
    expect(response.body).to include("Lenox Rd")
    expect(response.body).to include("Attn Office")
    expect(response.body).to include("Peabody")
    expect(response.body).to include("01960")
  end

  it "opens electric, plumbing, and gas from a parcel" do
    %w[Electric Plumbing Gas].each do |type|
      get new_permit_path(Permit_Type: type, parcel: parcel.ACCOUNT_NO)
      expect(response).to have_http_status(:ok), "expected #{type} from parcel"
    end
  end

  it "opens electric, plumbing, and gas from a building permit" do
    building = create(:building, Parcel: parcel.ACCOUNT_NO, Street_Name: "Oak St", Street_Number: "9")
    %w[Electric Plumbing Gas].each do |type|
      get new_permit_path(Permit_Type: type, BldPermit: building.id)
      expect(response).to have_http_status(:ok), "expected #{type} from building permit"
      expect(response.body).to include("Oak St")
    end
  end

  it "leaves applicant license class blank until chosen" do
    Licenseclass.seed_catalog!
    get new_permit_path(Permit_Type: "Electric", parcel: parcel.ACCOUNT_NO)
    expect(response).to have_http_status(:ok)

    applicant = response.body[/<select[^>]*name="electric\[License_Class\]".*?<\/select>/m]
    expect(applicant).to include("Select class")
    expect(applicant).to match(/<option[^>]*value=""/)
    expect(applicant).not_to match(/value="A"[^>]*selected|selected[^>]*value="A"/)

    licensee = response.body[/<select[^>]*name="electric\[License_Class_Two\]".*?<\/select>/m]
    expect(licensee).to include("Select class")
    expect(licensee).to match(/<option[^>]*value=""/)
    expect(licensee).not_to match(/value="E"[^>]*selected|selected[^>]*value="E"/)

    get new_permit_path(Permit_Type: "Plumbing", parcel: parcel.ACCOUNT_NO)
    plumber = response.body[/<select[^>]*name="plumbing\[Plumber_License_Type\]".*?<\/select>/m]
    expect(plumber).to include("Select class")
    expect(plumber).to match(/<option[^>]*value=""/)
  end

  it "fills signed-in contractor class and number together and lists them only then" do
    Licenseclass.seed_catalog!
    contractor = create(
      :contractor,
      :online_access,
      Name: "Erin Sparks",
      LicenseNumber: "28939",
      LicenseClass: "A",
      LicenseType: "Electric"
    )
    login_as contractor, scope: :contractor

    get new_permit_path(Permit_Type: "Electric", parcel: parcel.ACCOUNT_NO)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('value="28939"')

    applicant = response.body[/<select[^>]*name="electric\[License_Class\]".*?<\/select>/m]
    expect(applicant).to match(/value="A"[^>]*selected|selected[^>]*value="A"/)
    expect(response.body).to include("Erin Sparks")
  end

  it "fills plumbing, gas, and building class plus number for the signed-in contractor" do
    Licenseclass.seed_catalog!
    logout :user

    plumber = create(
      :contractor,
      :online_access,
      Name: "Quinn Pipe",
      LicenseNumber: "QP#{SecureRandom.hex(2)}",
      LicenseClass: "MP",
      LicenseType: "Plumbing"
    )
    login_as plumber, scope: :contractor
    get new_permit_path(Permit_Type: "Plumbing", parcel: parcel.ACCOUNT_NO)
    expect(response).to have_http_status(:ok)
    plumber_select = response.body[/<select[^>]*name="plumbing\[Plumber_License_Type\]".*?<\/select>/m]
    expect(plumber_select).to match(/value="MP"[^>]*selected|selected[^>]*value="MP"/)
    expect(response.body).to include(%(value="#{plumber.LicenseNumber}"))
    expect(response.body).to include("Quinn Pipe")

    get new_permit_path(Permit_Type: "Gas", parcel: parcel.ACCOUNT_NO)
    expect(response).to have_http_status(:ok)
    gas_select = response.body[/<select[^>]*name="plumbing\[Plumber_License_Type\]".*?<\/select>/m]
    expect(gas_select).to match(/value="MP"[^>]*selected|selected[^>]*value="MP"/)
    expect(response.body).to include("Quinn Pipe")

    logout :contractor
    builder = create(
      :contractor,
      :online_access,
      Name: "Sam Studs",
      LicenseNumber: "CS#{SecureRandom.hex(2)}",
      LicenseClass: "CS",
      LicenseType: "Building"
    )
    login_as builder, scope: :contractor
    get new_permit_path(Permit_Type: "Building", parcel: parcel.ACCOUNT_NO)
    expect(response).to have_http_status(:ok)
    building_select = response.body[/<select[^>]*name="building\[License_Class\]".*?<\/select>/m]
    expect(building_select).to match(/value="CS"[^>]*selected|selected[^>]*value="CS"/)
    expect(response.body).to include(%(value="#{builder.LicenseNumber}"))
    expect(response.body).to include("Sam Studs")
  end

  it "does not list a contractor on a new permit when only the number is present" do
    Licenseclass.seed_catalog!
    create(:contractor, Name: "Nora Nobody", LicenseNumber: "NOCLASS#{SecureRandom.hex(2)}", LicenseClass: "A")
    get new_permit_path(Permit_Type: "Electric", parcel: parcel.ACCOUNT_NO)
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Nora Nobody")
    applicant = response.body[/<select[^>]*name="electric\[License_Class\]".*?<\/select>/m]
    expect(applicant).not_to match(/value="A"[^>]*selected|selected[^>]*value="A"/)
  end

  it "lets electric and plumbing dashboards start from a building permit list" do
    electrician = create(
      :contractor,
      :online_access,
      LicenseNumber: "EL#{SecureRandom.hex(3)}",
      LicenseClass: "A",
      LicenseType: "Electric"
    )
    login_as electrician, scope: :contractor
    get contractor_dashboard_path
    expect(response.body).to include("New Permit From Bldg Permit")
    expect(response.body).to include("start=Electric")

    building = create(:building, Parcel: parcel.ACCOUNT_NO)
    get permits_path(Permit_Type: "Building", start: "Electric")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("choose a building permit to start a electric permit")
    expect(response.body).to include("New Electric Permit")
    expect(response.body).to include("BldPermit=#{building.id}")
  end

  it "offers new trade permits on a building permit show page" do
    building = create(:building, Parcel: parcel.ACCOUNT_NO)
    get permit_path(building, Permit_Type: "Building")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Start a permit from this building permit")
    expect(response.body).to include("New Electric Permit")
    expect(response.body).to include("New Plumbing Permit")
    expect(response.body).to include("New Gas Permit")
    expect(response.body).to include("BldPermit=#{building.id}")
  end

  it "lets an MP plumbing contractor start plumbing and gas from a parcel" do
    Licenseclass.seed_catalog!
    plumber = create(
      :contractor,
      :online_access,
      Name: "Quinn Pipe",
      LicenseNumber: "PL#{SecureRandom.hex(2)}",
      LicenseClass: "MP",
      LicenseType: "Plumbing"
    )
    logout :user
    login_as plumber, scope: :contractor

    get assessor_path(parcel)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Start a permit from this parcel")
    expect(response.body).to include("New Plumbing Permit")
    expect(response.body).to include("New Gas Permit")
    expect(response.body).to include("Permit_Type=Plumbing")
    expect(response.body).to include("Permit_Type=Gas")
    expect(response.body).to include("parcel=#{parcel.ACCOUNT_NO}")
    expect(response.body).not_to include("New Building Permit")
    expect(response.body).not_to include("New Electric Permit")
  end

  it "offers new permit actions on the parcel show page" do
    get assessor_path(parcel)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Start a permit from this parcel")
    expect(response.body).to include("New Building Permit")
    expect(response.body).to include("New Electric Permit")
    expect(response.body).to include("New Plumbing Permit")
    expect(response.body).to include("New Gas Permit")
    expect(response.body).to include("parcel=#{parcel.ACCOUNT_NO}")
    expect(response.body).to include("Permit_Type=Building")
    expect(response.body).to include("Permit_Type=Electric")
  end
end
