require 'rails_helper'

RSpec.describe "Contractor Sessions", type: :request do
  let(:contractor) { create(:contractor, :online_access) }

  describe "GET /contractor/login" do
    it "returns a success response" do
      get new_contractor_session_path
      expect(response).to be_successful
    end

    it "renders the login form" do
      get new_contractor_session_path
      expect(response).to render_template(:new)
    end
  end

  describe "POST /contractor/login" do
    context "with valid credentials" do
      it "logs in the contractor" do
        post contractor_session_path, params: { contractor: { email: contractor.Email, password: contractor.password } }
        expect(controller.send(:contractor_signed_in?)).to be true
      end

      it "redirects to the contractor dashboard" do
        post contractor_session_path, params: { contractor: { email: contractor.Email, password: contractor.password } }
        expect(response).to redirect_to(contractor_dashboard_path)
      end
    end

    context "with invalid credentials" do
      it "does not log in the contractor" do
        post contractor_session_path, params: { contractor: { email: contractor.Email, password: "wrong" } }
        expect(controller.send(:contractor_signed_in?)).to be false
      end

      it "redirects back to login" do
        post contractor_session_path, params: { contractor: { email: contractor.Email, password: "wrong" } }
        expect(response).to redirect_to(new_contractor_session_path)
      end
    end
  end

  describe "DELETE /contractor/logout" do
    before do
      sign_in contractor, scope: :contractor
    end

    it "logs out the contractor" do
      delete destroy_contractor_session_path
      expect(controller.send(:contractor_signed_in?)).to be false
    end

    it "redirects to the login page" do
      delete destroy_contractor_session_path
      expect(response).to redirect_to(new_contractor_session_path)
    end
  end
end
