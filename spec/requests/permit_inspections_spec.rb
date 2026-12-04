require "rails_helper"

RSpec.describe "Permit show inspections and final close", type: :request do
  include Warden::Test::Helpers

  after { Warden.test_reset! }

  before do
    unless Permitnumber.exists?(1)
      Permitnumber.create!(
        id: 1,
        electricnumber: 1000,
        buildingnumber: 2000,
        plumbingnumber: 3000,
        gasnumber: 4000,
        cinumber: 5000,
        utilnumber: 6000,
        conumber: 7000,
        year: Date.today.year.to_s,
        ticketnumber: 1,
        appnumber: 1
      )
    end
  end

  let(:inspector) { create(:user, :electric_inspector, name: "Final Inspector") }
  def issued_electric(number)
    create(
      :electric,
      Permit: number,
      status: 10,
      License_Number: 711_111,
      License_Class: "Master Electrician",
      Description: "Service upgrade"
    )
  end

  it "shows inspections on permit show for staff" do
    permit = issued_electric("EFIN01")
    create(
      :inspection,
      Permit: permit.Permit,
      permitType: "Electric",
      InspectionType: "Final",
      Inspector: "Final Inspector",
      PermitDescription: "Final walkthrough"
    )
    login_as inspector, scope: :user

    get permit_path(permit, Permit_Type: "Electric")

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Inspections")
    expect(response.body).to include("Final")
    expect(response.body).to include("Test inspection notes")
  end

  it "closes an issued permit when a Final inspection is passed" do
    permit = issued_electric("EFIN02")
    inspection = create(
      :inspection,
      Permit: permit.Permit,
      permitType: "Electric",
      InspectionType: "Rough",
      Inspector: "Final Inspector",
      Pass: false,
      Fail: false
    )
    login_as inspector, scope: :user

    patch inspection_path(inspection), params: { inspection: { InspectionType: "Final", Pass: true } }

    expect(response).to redirect_to(inspection_path(inspection))
    permit.reload
    expect(permit.Final_Co).to be_truthy
    expect(permit.status).to eq(11)
    expect(permit).to be_closed
  end
end
