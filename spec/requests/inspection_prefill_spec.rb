require "rails_helper"

RSpec.describe "Inspection form prefill", type: :request do
  include Warden::Test::Helpers

  let(:admin) { create(:user, :admin, name: "Prefill Inspector") }

  after { Warden.test_reset! }

  it "fills permit address, parcel, and description when opened from a permit" do
    permit = create(
      :electric,
      Permit: "EPREF01",
      Street_Name: "Oak Ave",
      Street_Number: 45,
      Parcel: "P-99",
      Description: "Service upgrade",
      Unit: "2"
    )
    login_as admin, scope: :user

    get new_inspection_path(MyPermit: permit.Permit, Permit_Type: "Electric")

    expect(response).to have_http_status(:ok)
    inspection = assigns(:inspection)
    expect(inspection.Permit).to eq("EPREF01")
    expect(inspection.permitType).to eq("Electric")
    expect(inspection.Parcel).to eq("P-99")
    expect(inspection.ApptLocation).to eq("Oak Ave")
    expect(inspection.Street_Number.to_i).to eq(45)
    expect(inspection.Unit.to_i).to eq(2)
    expect(inspection.PermitDescription).to eq("Service upgrade")
    expect(inspection.Inspector).to eq("Prefill Inspector")
    expect(response.body).to include("Oak Ave")
    expect(response.body).to include("P-99")
    expect(response.body).to include("Service upgrade")
  end

  it "fills parcel address when opened from a parcel" do
    assessor = create(
      :assessor,
      ACCOUNT_NO: "LOT-PREF-1",
      STREET_NAME: "Elm Street",
      STREET_NUMBER: "88"
    )
    login_as admin, scope: :user

    get new_inspection_path(Parcel: assessor.ACCOUNT_NO)

    expect(response).to have_http_status(:ok)
    inspection = assigns(:inspection)
    expect(inspection.Parcel).to eq("LOT-PREF-1")
    expect(inspection.ApptLocation).to eq("Elm Street")
    expect(inspection.Street_Number.to_i).to eq(88)
    expect(inspection.Inspector).to eq("Prefill Inspector")
    expect(response.body).to include("Elm Street")
    expect(response.body).to include("LOT-PREF-1")
  end

  it "opens calendar inspection events in the inspection popup, not the main page" do
    js = Rails.root.join("app/assets/javascripts/layouts_application.js").read
    click = js[/eventClick:\s*function\(info\)\s*\{.*?\n      \}/m]
    expect(click).to include("preventDefault")
    expect(click).to include("window.open")
    expect(click).to include("inspection_window")
    expect(click).not_to include("window.opener.location.href")
    expect(click).not_to include("window.location.href = info.event.url")
  end

  it "adds a New Inspection menu from a parcel" do
    layout = Rails.root.join("app/views/layouts/application.html.erb").read
    expect(layout).to include("Parcel: @assessor.ACCOUNT_NO")
    expect(layout).to include("controller: 'inspections'")
    expect(layout).to include("action: 'new'")
  end
end
