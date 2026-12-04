# spec/requests/contractor_permit_access_spec.rb
require 'rails_helper'

RSpec.describe "Contractor Permit Access", type: :request do
  include Warden::Test::Helpers

  describe "GET /permits/:id?Permit_Type=Electric" do
    context "when contractor is signed in" do
      let(:contractor) { create(:contractor, LicenseNumber: "LIC100", LicenseClass: "Master Electrician") }
      let(:electric_permit) { create(:electric, License_Number: "LIC100", License_Class: "Master Electrician", status: 0) }

      before do
        login_as contractor, scope: :contractor
      end

      it "allows contractor to view their permit" do
        get permit_path(id: electric_permit.id, Permit_Type: 'Electric')
        expect(response).to have_http_status(:success)
      end

    end

    context "contractor permit menus" do
      let(:menu_license) { rand(800_000..899_999) }
      let(:menu_contractor) do
        create(
          :contractor,
          :online_access,
          LicenseNumber: menu_license.to_s,
          LicenseClass: "Master Electrician"
        )
      end

      before { login_as menu_contractor, scope: :contractor }

      it "shows Edit Permit on a draft and never New Inspection" do
        draft = create(
          :electric,
          License_Number: menu_license,
          License_Class: "Master Electrician",
          status: 0
        )
        get permit_path(id: draft.id, Permit_Type: "Electric")
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Edit Permit")
        expect(response.body).not_to include("New Inspection")
      end

      it "hides Edit Permit and New Inspection after the permit is submitted" do
        submitted = create(
          :electric,
          License_Number: menu_license,
          License_Class: "Master Electrician",
          status: 1
        )
        get permit_path(id: submitted.id, Permit_Type: "Electric")
        expect(response).to have_http_status(:ok)
        expect(response.body).not_to include("Edit Permit")
        expect(response.body).not_to include("New Inspection")
      end
    end

    context "when contractor is not signed in" do
      let(:contractor) { create(:contractor, LicenseNumber: "LIC101", LicenseClass: "Master Electrician") }
      let(:electric_permit) { create(:electric, License_Number: "LIC101", License_Class: "Master Electrician", status: 0) }

      it "redirects to contractor login" do
        get permit_path(id: electric_permit.id, Permit_Type: 'Electric')
        expect(response).to redirect_to(new_contractor_session_path)
      end
    end
  end

  describe "GET /permits/:id/edit?Permit_Type=Electric" do
    context "when contractor is signed in" do
      context "with draft permit" do
        let(:contractor) { create(:contractor, :online_access, LicenseNumber: "200001", LicenseClass: "Master Electrician") }
        let(:electric_permit) { create(:electric, License_Number: 200_001, License_Class: "Master Electrician", status: 0) }

        before do
          login_as contractor, scope: :contractor
        end

        it "allows contractor to edit their draft permit" do
          get edit_permit_path(id: electric_permit.id, Permit_Type: 'Electric')
          expect(response).to have_http_status(:success)
        end
      end

      context "with submitted permit" do
        let(:contractor) { create(:contractor, :online_access, LicenseNumber: "200002", LicenseClass: "Master Electrician") }
        let(:submitted_permit) { create(:electric, License_Number: 200_002, License_Class: "Master Electrician", status: 1) }

        before do
          login_as contractor, scope: :contractor
        end

        it "allows contractor to edit their submitted permit" do
          get edit_permit_path(id: submitted_permit.id, Permit_Type: 'Electric')
          expect(response).to have_http_status(:success)
        end
      end

      context "with approved permit" do
        let(:contractor) { create(:contractor, :online_access, LicenseNumber: "200003", LicenseClass: "Master Electrician") }
        let(:approved_permit) { create(:electric, License_Number: 200_003, License_Class: "Master Electrician", status: 4) }

        before do
          login_as contractor, scope: :contractor
        end

        it "denies contractor from editing approved permit" do
          get edit_permit_path(id: approved_permit.id, Permit_Type: 'Electric')
          expect(response).to have_http_status(:forbidden).or be_redirect
        end
      end
    end
  end
end
