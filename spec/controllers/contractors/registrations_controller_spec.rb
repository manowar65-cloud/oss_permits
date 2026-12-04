require "rails_helper"

RSpec.describe Contractors::RegistrationsController, type: :controller do
  let(:existing_contractor) do
    record = create(:contractor, Online_Access: false)
    record.update_columns(Online_Access: true, encrypted_password: "")
    record
  end

  before do
    @request.env["devise.mapping"] = Devise.mappings[:contractor]
  end

  describe "GET #new" do
    it "loads the contractor when the session has a pending id" do
      session[:pending_contractor_id] = existing_contractor.id
      get :new
      expect(assigns(:contractor)).to eq(existing_contractor)
      expect(response).to have_http_status(:success)
    end

    it "redirects to login when there is no pending contractor" do
      get :new, params: { email: existing_contractor.Email }
      expect(response).to redirect_to(new_contractor_session_path)
    end
  end
end
