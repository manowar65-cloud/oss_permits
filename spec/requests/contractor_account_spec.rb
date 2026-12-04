require "rails_helper"

RSpec.describe "Contractor My Account", type: :request do
  include Warden::Test::Helpers

  let(:contractor) do
    create(
      :contractor,
      :online_access,
      Name: "Erin Sparks",
      Firm: "Sparks Electric LLC",
      LicenseNumber: "ACCT#{SecureRandom.hex(2)}",
      LicenseClass: "A",
      LicenseType: "Electric",
      Email: "erin-acct-#{SecureRandom.hex(2)}@sparks.test"
    )
  end

  after { Warden.test_reset! }

  it "opens My Account from the profile menu on the contractor dashboard" do
    login_as contractor, scope: :contractor
    get contractor_dashboard_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("profile-menu")
    expect(response.body).to include("My Account")
    expect(response.body).to include(contractor_account_path)
    expect(response.body).to include("Logout")
    expect(response.body).not_to include("Welcome, #{contractor.Name}")
    expect(response.body).not_to include("contractor-welcome")
  end

  it "lets a contractor edit contact details but not license class or number" do
    login_as contractor, scope: :contractor
    get contractor_account_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("My Account")
    expect(response.body).to include(contractor.LicenseClass)
    expect(response.body).to include(contractor.LicenseNumber)
    expect(response.body).not_to include('name="contractor[LicenseClass]"')
    expect(response.body).not_to include('name="contractor[LicenseNumber]"')

    patch contractor_account_path, params: {
      contractor: {
        Name: "Erin Sparks Updated",
        Phone: "978-555-0199",
        LicenseClass: "E",
        LicenseNumber: "HACKED"
      }
    }

    expect(response).to redirect_to(contractor_account_path)
    contractor.reload
    expect(contractor.Name).to eq("Erin Sparks Updated")
    expect(contractor.Phone).to eq("978-555-0199")
    expect(contractor.LicenseClass).to eq("A")
    expect(contractor.LicenseNumber).to start_with("ACCT")
  end

  it "sends visitors to contractor login" do
    get contractor_account_path
    expect(response).to redirect_to(new_contractor_session_path)
  end
end
