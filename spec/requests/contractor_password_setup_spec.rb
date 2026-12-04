require "rails_helper"

RSpec.describe "Contractor first-time password setup", type: :request do
  let(:contractor) do
    record = create(:contractor, Online_Access: false)
    record.update_columns(Online_Access: true, encrypted_password: "")
    record
  end

  it "does not open password setup from email alone" do
    get new_contractor_registration_path, params: { email: contractor.Email }
    expect(response).to redirect_to(new_contractor_session_path)
  end

  it "lets a session-bound contractor set a password after login" do
    post contractor_session_path, params: { contractor: { email: contractor.Email, password: "unused" } }
    expect(response).to redirect_to(new_contractor_registration_path)

    get new_contractor_registration_path
    expect(response).to have_http_status(:ok)

    post contractor_registration_path, params: {
      contractor: { password: "password123", password_confirmation: "password123" }
    }
    expect(response).to redirect_to(contractor_dashboard_path)
    expect(contractor.reload.valid_password?("password123")).to be true
  end
end
