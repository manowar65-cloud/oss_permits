require "rails_helper"

RSpec.describe "Inspector permit status changes", type: :request do
  include Warden::Test::Helpers

  let!(:setting) { create(:appsetting) }

  after { Warden.test_reset! }

  def submitted(factory, type)
    attrs = { Permit: "APP#{rand(1000..9999)}", status: 1 }
    attrs[:Permit_Type] = type if factory == :plumbing || factory == :building
    create(factory, attrs)
  end

  shared_examples "can start review" do |factory, type|
    it "moves a submitted #{type} application to under review" do
      permit = submitted(factory, type)
      login_as inspector, scope: :user

      get change_status_permit_path(permit, Permit_Type: type)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("under_review")
      expect(response.body).to include("Change Permit Status")

      patch update_status_permit_path(permit, Permit_Type: type), params: { status: "under_review", reason: "Starting review" }

      expect(response).to redirect_to(permit_path(id: permit.id, Permit_Type: type))
      follow_redirect!
      expect(response.body).not_to include("You don't have permission to change permit status")
      expect(permit.reload.status).to eq(2)
    end
  end

  context "plumbing inspector" do
    let(:inspector) { create(:user, :plumbing_inspector) }

    include_examples "can start review", :plumbing, "Plumbing"
    include_examples "can start review", :plumbing, "Gas"

    it "is blocked from changing an electric permit" do
      permit = submitted(:electric, "Electric")
      login_as inspector, scope: :user

      patch update_status_permit_path(permit, Permit_Type: "Electric"), params: { status: "under_review", reason: "Wrong trade" }

      expect(response).to have_http_status(:forbidden).or satisfy { |res| res.redirect? && permit.reload.status == 1 }
    end
  end

  context "gas inspector" do
    let(:inspector) { create(:user, :gas_inspector) }

    include_examples "can start review", :plumbing, "Gas"
  end

  context "electric inspector" do
    let(:inspector) { create(:user, :electric_inspector) }

    include_examples "can start review", :electric, "Electric"
  end

  context "building inspector" do
    let(:inspector) { create(:user, :building_inspector) }

    include_examples "can start review", :building, "Building"
  end
end
