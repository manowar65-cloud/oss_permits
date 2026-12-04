require 'rails_helper'

RSpec.describe "Security and Authorization", type: :request do
  include Warden::Test::Helpers
  
  let(:user) { create(:user) }
  let(:admin) { create(:user, roles: ['admin']) }

  after { Warden.test_reset! }

  describe "Authentication" do
    context "when not authenticated" do
      it "redirects to sign in for protected pages" do
        get "/dashboard/index"
        expect(response).to redirect_to("/users/sign_in")
      end
    end

    context "with valid credentials" do
      before do
        login_as(admin, scope: :user)
      end

      it "allows access to protected pages" do
        get "/dashboard/index"
        expect(response).to have_http_status(:success)
      end
    end
  end

  describe "Role-based Access Control" do
    context "with admin user" do
      before do
        login_as(admin, scope: :user)
      end

      it "allows admin to access users" do
        get "/users"
        expect(response).to have_http_status(:success)
      end
    end
  end

  describe "Session Management" do
    context "when not authenticated" do
      it "requires authentication" do
        get "/dashboard/index"
        expect(response).not_to have_http_status(:success)
      end
    end
  end

  describe "role mass assignment" do
    it "does not honor roles on registration" do
      post user_registration_path, params: {
        user: {
          name: "Escalation Attempt",
          email: "escalate@example.com",
          title: "Contractor",
          password: "password123",
          password_confirmation: "password123",
          roles: ["admin"]
        }
      }

      created = User.find_by(email: "escalate@example.com")
      expect(created).to be_present
      expect(created.roles).to eq(["Online"])
      expect(created.admin?).to be(false)
    end

    it "does not let a signed-in user promote themselves via account update" do
      login_as(user, scope: :user)
      patch user_registration_path, params: {
        user: {
          name: user.name,
          email: user.email,
          current_password: "password123",
          roles: ["admin", "Manager"]
        }
      }

      user.reload
      expect(user.roles).not_to include("admin")
      expect(user.roles).not_to include("Manager")
      expect(user.admin?).to be(false)
    end
  end

  describe "user administration" do
    it "blocks non-admins from the user index" do
      login_as(user, scope: :user)
      get users_path
      expect(response).to redirect_to(root_path)
    end

    it "blocks non-admins from viewing another user" do
      other = create(:user)
      login_as(user, scope: :user)
      get user_path(other)
      expect(response).to redirect_to(root_path)
    end
  end

  describe "app settings" do
    it "blocks non-admins from editing app settings" do
      login_as(user, scope: :user)
      get edit_appsetting_path(1)
      expect(response).to redirect_to(root_path)
    end
  end

  describe "contractor permit access" do
    let(:contractor) { create(:contractor, :online_access, LicenseClass: "Master Electrician", LicenseNumber: rand(80_000..89_999).to_s) }
    let(:other_contractor) { create(:contractor, :online_access, LicenseClass: "Master Electrician", LicenseNumber: rand(90_000..99_999).to_s) }
    let!(:own_permit) { create(:electric, License_Number: contractor.LicenseNumber, License_Class: contractor.LicenseClass, Approval: false, Fee: 50) }
    let!(:other_permit) { create(:electric, License_Number: other_contractor.LicenseNumber, License_Class: other_contractor.LicenseClass, Approval: false, Fee: 75) }

    before { login_as(contractor, scope: :contractor) }

    it "allows a contractor to read another contractor's permit" do
      get permit_path(other_permit, Permit_Type: "Electric")
      expect(response).to have_http_status(:success)
    end

    it "does not let a contractor update another contractor's permit" do
      patch permit_path(other_permit, Permit_Type: "Electric"), params: {
        Permit_Type: "Electric",
        electric: { Description: "hijacked" }
      }
      expect(response).not_to have_http_status(:success)
      expect(other_permit.reload.Description).not_to eq("hijacked")
    end

    it "ignores Approval and Fee on a contractor's own permit update" do
      patch permit_path(own_permit, Permit_Type: "Electric"), params: {
        Permit_Type: "Electric",
        electric: { Description: "Updated work", Approval: true, Fee: 1 }
      }
      own_permit.reload
      expect(own_permit.Description).to eq("Updated work")
      expect(own_permit.Approval).to eq(false)
      expect(own_permit.Fee.to_f).to eq(50)
    end
  end

  describe "contractor online payment" do
    let(:contractor) { create(:contractor, :online_access, LicenseClass: "Master Electrician", LicenseNumber: rand(70_000..79_999).to_s) }
    let(:other) { create(:contractor, :online_access, LicenseClass: "Master Electrician", LicenseNumber: rand(60_000..69_999).to_s) }
    let!(:own_due) do
      create(:electric, License_Number: contractor.LicenseNumber, License_Class: contractor.LicenseClass, Fee: 125).tap { |p| p.update_column(:status, 8) }
    end
    let!(:other_due) do
      create(:electric, License_Number: other.LicenseNumber, License_Class: other.LicenseClass, Fee: 125).tap { |p| p.update_column(:status, 8) }
    end

    before { login_as(contractor, scope: :contractor) }

    it "allows a contractor to open checkout for their own payment-required permit" do
      get new_payment_path(paymentable_type: "Electric", paymentable_id: own_due.id)
      expect(response).to have_http_status(:success)
    end

    it "does not let a contractor open checkout for another contractor's permit" do
      get new_payment_path(paymentable_type: "Electric", paymentable_id: other_due.id)
      expect(response).to redirect_to(permit_path(other_due, Permit_Type: "Electric"))
    end
  end

  describe "workflow dashboard" do
    it "loads for a manager using assigned_permits" do
      manager = create(:user, :manager)
      login_as(manager, scope: :user)
      get workflow_dashboard_path
      expect(response).to have_http_status(:success)
      expect(response.body).to include("Workflow")
    end
  end

  describe "payments" do
    let(:clerk) { create(:user, :clerk) }
    let(:building) { create(:building, Fee: 200, status: 8) }

    it "rejects unsafe paymentable types" do
      login_as(clerk, scope: :user)
      post record_payment_payments_path, params: {
        paymentable_type: "User",
        paymentable_id: admin.id,
        payment_method: "cash",
        amount: 1
      }
      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)["error"]).to eq("Invalid record type")
    end

    it "records the server-side fee instead of a client-supplied amount" do
      login_as(clerk, scope: :user)
      post record_payment_payments_path, params: {
        paymentable_type: "Building",
        paymentable_id: building.id,
        payment_method: "cash",
        amount: 1,
        payment_date: Date.current
      }
      expect(response).to have_http_status(:success)
      payment = Payment.order(:id).last
      expect(payment.amount.to_f).to eq(200)
    end
  end
end
