require "rails_helper"

RSpec.describe "Authorization matrix", type: :request do
  include Warden::Test::Helpers
  include ActionDispatch::TestProcess::FixtureFile

  let!(:setting) { create(:appsetting) }
  let(:parcel) { create(:assessor) }
  let(:lic_a) { rand(210_000..219_999) }
  let(:lic_b) { rand(220_000..229_999) }
  let(:owner) do
    create(:contractor, :online_access, LicenseNumber: lic_a.to_s, LicenseClass: "Master Electrician", LicenseType: "Electric")
  end
  let(:other) do
    create(:contractor, :online_access, LicenseNumber: lic_b.to_s, LicenseClass: "Master Electrician", LicenseType: "Electric")
  end
  let(:own_draft) do
    create(:electric, Permit: "APP#{rand(1000..9999)}", status: 0, License_Number: lic_a, License_Class: "Master Electrician", Parcel: parcel.ACCOUNT_NO)
  end
  let(:other_draft) do
    create(:electric, Permit: "APP#{rand(1000..9999)}", status: 0, License_Number: lic_b, License_Class: "Master Electrician", Description: "Other draft")
  end
  let(:own_issued) do
    create(:electric, Permit: "E#{rand(1000..9999)}", status: 10, License_Number: lic_a, License_Class: "Master Electrician")
  end
  let(:plumbing) { create(:plumbing, Permit: "APP#{rand(1000..9999)}", status: 1, Permit_Type: "Plumbing") }
  let(:pdf) { Rails.root.join("spec/fixtures/files/test.pdf") }

  after { Warden.test_reset! }

  def sign_in!(record, scope)
    logout(:contractor)
    logout(:user)
    login_as record, scope: scope
  end

  def denied
    satisfy { |res| res.redirect? || res.status == 403 }
  end

  describe "visitors" do
    it "are sent to login for permits, documents, tickets, and users" do
      get permit_path(own_draft, Permit_Type: "Electric")
      expect(response).to redirect_to(new_contractor_session_path)

      get new_document_path(Parcel: parcel.ACCOUNT_NO)
      expect(response).to be_redirect

      get new_ticket_path(Parcel: parcel.ACCOUNT_NO)
      expect(response).to redirect_to(new_user_session_path)

      get users_path
      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe "contractors" do
    it "can read any permit (current LAN rule) but cannot edit another contractor's draft" do
      sign_in! owner, :contractor
      get permit_path(other_draft, Permit_Type: "Electric")
      expect(response).to have_http_status(:ok)

      get edit_permit_path(other_draft, Permit_Type: "Electric")
      expect(response).to denied

      patch permit_path(other_draft, Permit_Type: "Electric"), params: {
        Permit_Type: "Electric",
        electric: { Description: "hijacked" }
      }
      expect(other_draft.reload.Description).to eq("Other draft")
    end

    it "can edit their own draft and cannot edit an issued permit" do
      sign_in! owner, :contractor
      get edit_permit_path(own_draft, Permit_Type: "Electric")
      expect(response).to have_http_status(:ok)

      get edit_permit_path(own_issued, Permit_Type: "Electric")
      expect(response).to denied
    end

    it "cannot change status, pay, or attach on another contractor's permit" do
      other_due = create(:electric, Permit: "APP#{rand(1000..9999)}", status: 8, License_Number: lic_b, License_Class: "Master Electrician", Fee: 80)
      sign_in! owner, :contractor

      patch update_status_permit_path(other_draft, Permit_Type: "Electric"), params: { status: "submitted", reason: "nope" }
      expect(other_draft.reload.status).to eq(0)

      get new_payment_path(paymentable_type: "Electric", paymentable_id: other_due.id)
      expect(response).to be_redirect

      expect {
        post attachments_path, params: {
          attachment: {
            name: "steal",
            attachable_type: "Electric",
            attachable_id: other_draft.id,
            data: fixture_file_upload(pdf, "application/pdf")
          }
        }
      }.not_to change(Attachment, :count)
    end

    it "cannot open another contractor's receipt" do
      pay = create(
        :payment,
        paymentable: own_issued,
        amount: 50,
        status: :completed,
        contractor: other
      )
      sign_in! owner, :contractor
      own_issued.update_columns(License_Number: lic_a)
      foreign = create(:electric, Permit: "E#{rand(1000..9999)}", status: 10, License_Number: lic_b, License_Class: "Master Electrician")
      pay.update_columns(paymentable_id: foreign.id, paymentable_type: "Electric", contractor_id: other.id)

      get receipt_payment_path(pay)
      expect(response).to denied
    end

    it "cannot create documents, tickets, or templates" do
      sign_in! owner, :contractor
      get assessor_path(parcel)
      expect(response.body).not_to include("New Document")
      expect(response.body).not_to include("New Call")
      expect(response.body).not_to include("New Template")

      get new_doctype_path
      expect(response.body).to include("not authorized").or include("Access Denied").or satisfy { response.redirect? }
    end

    it "cannot open the staff user index" do
      sign_in! owner, :contractor
      get users_path
      expect(response).to be_redirect
    end
  end

  describe "inspectors" do
    it "cannot change status on another trade" do
      sign_in! create(:user, :electric_inspector), :user
      patch update_status_permit_path(plumbing, Permit_Type: "Plumbing"), params: { status: "under_review", reason: "wrong trade" }
      expect(plumbing.reload.status).to eq(1)
    end

    it "cannot manage users" do
      sign_in! create(:user, :plumbing_inspector), :user
      get users_path
      expect(response).to redirect_to(root_path)
    end

    it "can open new document, ticket, and template forms" do
      sign_in! create(:user, :building_inspector), :user
      get new_document_path(Parcel: parcel.ACCOUNT_NO)
      expect(response).to have_http_status(:ok)
      get new_ticket_path(Parcel: parcel.ACCOUNT_NO)
      expect(response).to have_http_status(:ok)
      get new_doctype_path
      expect(response).to have_http_status(:ok)
    end
  end

  describe "clerks" do
    it "cannot open the admin user index" do
      sign_in! create(:user, :clerk), :user
      get users_path
      expect(response).to redirect_to(root_path)
    end
  end

  describe "admins" do
    it "can open the user index" do
      sign_in! create(:user, :admin), :user
      get users_path
      expect(response).to have_http_status(:ok)
    end
  end
end
