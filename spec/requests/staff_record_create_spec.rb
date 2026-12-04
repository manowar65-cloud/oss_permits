require "rails_helper"

RSpec.describe "Staff create documents, templates, and tickets", type: :request do
  include Warden::Test::Helpers

  let!(:setting) { create(:appsetting) }
  let!(:permitnumber) do
    Permitnumber.first || create(:permitnumber, id: 1, year: Date.current.year.to_s, ticketnumber: 1)
  end
  let(:parcel) { create(:assessor) }
  let(:electric) { create(:electric, Parcel: parcel.ACCOUNT_NO) }

  after { Warden.test_reset! }

  shared_examples "can add documents templates and tickets" do
    it "shows New Document and New Call on a parcel" do
      get assessor_path(parcel)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("New Document")
      expect(response.body).to include("New Call")
      expect(response.body).not_to include("You are not authorized to create documents")
    end

    it "shows New Document on an electric permit" do
      get permit_path(electric, Permit_Type: "Electric")
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("New Document")
    end

    it "shows New Template on the templates index" do
      get doctypes_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("New Template")
    end

    it "opens the new document form from a parcel" do
      get new_document_path(Parcel: parcel.ACCOUNT_NO)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("New Document")
      expect(response.body).not_to include("You are not authorized to create documents")
    end

    it "opens the new document form from an electric permit" do
      get new_document_path(Permit_Type: "Electric", Permit_No: electric.Permit)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("New Document")
      expect(response.body).to include("Electric Permit ##{electric.Permit}")
    end

    it "fills Send To from the parcel owner and mailing address" do
      parcel.update!(
        OWNER_NAME_1: "Erin Sparks",
        OWNER_NAME_2: "Chris Sparks",
        MAILING_ADDRESS_1: "PO Box 12",
        MAILING_ADDRESS_2: "Attn Office",
        CITY: "Peabody",
        STATE_OR_COUNTRY: "MA",
        ZIP_CODE: "01960"
      )
      create(
        :contractor,
        :online_access,
        LicenseNumber: electric.License_Number.to_s,
        LicenseClass: electric.License_Class,
        Name: "Not The Owner",
        Firm: "Wrong Firm LLC",
        Address: "9 Contractor Rd",
        City: "Salem",
        State: "NH",
        Zip: "03079"
      )

      get new_document_path(Permit_Type: "Electric", Permit_No: electric.Permit)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Erin Sparks Chris Sparks")
      expect(response.body).to include("PO Box 12 Attn Office")
      expect(response.body).to include("Peabody")
      expect(response.body).to include("01960")
      expect(response.body).not_to include("Wrong Firm LLC")
      expect(response.body).not_to include("9 Contractor Rd")
    end

    it "opens the new ticket form from a parcel" do
      get new_ticket_path(Parcel: parcel.ACCOUNT_NO)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("New Ticket")
      expect(response.body).not_to include("You are not authorized to manage this section")
    end

    it "opens the new template form" do
      get new_doctype_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("New Template")
      expect(response.body).not_to include("You are not authorized to manage this section")
    end
  end

  %i[electric_inspector building_inspector plumbing_inspector gas_inspector].each do |trait|
    context trait.to_s.tr("_", " ") do
      before { login_as create(:user, trait), scope: :user }
      include_examples "can add documents templates and tickets"
    end
  end

  context "clerk" do
    before { login_as create(:user, :clerk), scope: :user }
    include_examples "can add documents templates and tickets"
  end

  it "does not show those create actions to a contractor" do
    contractor = create(:contractor, :online_access, LicenseClass: "A", LicenseType: "Electric")
    login_as contractor, scope: :contractor

    get assessor_path(parcel)
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("New Document")
    expect(response.body).not_to include("New Call")
    expect(response.body).not_to include("New Template")
  end
end
