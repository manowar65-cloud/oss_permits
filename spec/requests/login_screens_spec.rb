require "rails_helper"

RSpec.describe "Login screens", type: :request do
  it "makes Contractor Login readable on the staff login page" do
    get new_user_session_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Contractor Login")
    expect(response.body).to include(new_contractor_session_path)

    css = Rails.root.join("app/assets/stylesheets/sessions.css").read
    expect(css).to match(/\.login-links a\s*\{[^}]*color:\s*#fff/)
    expect(css).not_to match(/\.login-links a\s*\{[^}]*color:\s*#667eea/)
  end

  it "uses the same login card as staff on the contractor login page" do
    get new_contractor_session_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("login-card")
    expect(response.body).to include("login-title")
    expect(response.body).to include("Staff Login")
    expect(response.body).not_to include("contractor-login")
    expect(response.body).not_to include("Back to Main Site")
    expect(response.body).not_to include("min-height: 100vh")
  end
end
