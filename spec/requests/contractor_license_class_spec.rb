require "rails_helper"

RSpec.describe "Contractor license class is required", type: :request do
  include Warden::Test::Helpers

  let(:admin) { create(:user, :admin) }

  after { Warden.test_reset! }

  before { login_as admin, scope: :user }

  it "does not create a contractor without LicenseClass" do
    expect {
      post contractors_path, params: {
        contractor: {
          Name: "No Class",
          LicenseNumber: "NOCLASS1",
          LicenseClass: "",
          Firm: "Blank Class LLC",
          Online_Access: false
        }
      }
    }.not_to change(Contractor, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to match(/license class/i)
  end

  it "creates a contractor when LicenseClass is present" do
    expect {
      post contractors_path, params: {
        contractor: {
          Name: "Has Class",
          LicenseNumber: "HASCLASS1",
          LicenseClass: "Master Electrician",
          Firm: "Classed Electric",
          Online_Access: false
        }
      }
    }.to change(Contractor, :count).by(1)

    expect(Contractor.find_by(LicenseNumber: "HASCLASS1").LicenseClass).to eq("Master Electrician")
  end

  it "requires License Class on the new contractor form" do
    create(:licenseclass, Name: "Master Electrician")
    get new_contractor_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("License Class")
    expect(response.body).to match(/id="contractor_LicenseClass"[^>]*required|required="required"[^>]*id="contractor_LicenseClass"/)
  end

  it "starts applicant License Class blank on the electric permit form" do
    create(:appsetting)
    parcel = create(:assessor)
    get new_permit_path(Permit_Type: "Electric", parcel: parcel.ACCOUNT_NO)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Applicant")
    expect(response.body).to include("Select class")
    expect(response.body).to match(/electric\[License_Class\][^>]*>\s*<option[^>]*value=""/)
  end
end
