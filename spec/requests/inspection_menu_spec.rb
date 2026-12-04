require "rails_helper"

RSpec.describe "Staff New Inspection menu", type: :request do
  include Warden::Test::Helpers

  let!(:setting) { create(:appsetting) }
  let(:inspector) { create(:user, :electric_inspector) }
  let(:clerk) { create(:user, :clerk) }
  let(:parcel) { create(:assessor) }
  let(:electric) { create(:electric, Parcel: parcel.ACCOUNT_NO) }
  let(:building) { create(:building, Parcel: parcel.ACCOUNT_NO) }
  let(:plumbing) { create(:plumbing, Parcel: parcel.ACCOUNT_NO, Permit_Type: "Plumbing") }
  let(:ticket) { create(:ticket, Parcel: parcel.ACCOUNT_NO) }

  after { Warden.test_reset! }

  shared_examples "can add inspections" do
    it "shows New Inspection on an electric permit" do
      get permit_path(electric, Permit_Type: "Electric")
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("New Inspection")
      expect(response.body).to include("Permit_Type=Electric")
    end

    it "shows New Inspection on a building permit" do
      get permit_path(building, Permit_Type: "Building")
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("New Inspection")
    end

    it "shows New Inspection on a plumbing permit" do
      get permit_path(plumbing, Permit_Type: "Plumbing")
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("New Inspection")
    end

    it "shows New Inspection on a parcel" do
      get assessor_path(parcel)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("New Inspection")
    end

    it "shows New Inspection on a ticket" do
      get ticket_path(ticket)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("New Inspection")
    end
  end

  context "electric inspector" do
    before { login_as inspector, scope: :user }
    include_examples "can add inspections"
  end

  context "clerk" do
    before { login_as clerk, scope: :user }
    include_examples "can add inspections"
  end

  it "does not show New Inspection to a contractor" do
    contractor = create(:contractor, :online_access, LicenseClass: "A", LicenseType: "Electric")
    login_as contractor, scope: :contractor
    get permit_path(electric, Permit_Type: "Electric")
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("New Inspection")
  end
end
