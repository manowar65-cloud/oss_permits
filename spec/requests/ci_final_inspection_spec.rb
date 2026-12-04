require "rails_helper"

RSpec.describe "CI final inspection notify", type: :request do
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

  it "records inspection date and next notify year when a Final CI inspection is passed" do
    admin = create(:user, :admin)
    login_as admin, scope: :user
    ci = create(
      :certinspection,
      Notify_Month: "MARCH",
      Notify_Year: 2012,
      Date_Issued: Date.new(2011, 3, 1),
      Date_Expires: Date.new(2012, 3, 15),
      Permit: "110187"
    )
    inspection = create(
      :inspection,
      Permit: ci.Permit,
      permitType: "CI",
      InspectionType: "Rough",
      Pass: false,
      Fail: false,
      ApptStart: Time.zone.parse("2026-08-20 12:00")
    )

    patch inspection_path(inspection), params: {
      inspection: {
        InspectionType: "Final",
        Pass: "1",
        Fail: "0",
        ApptStart: "2026-08-20 12:00 pm"
      }
    }

    expect(response).to redirect_to(inspection_path(inspection))
    ci.reload
    expect(ci.Inspection_Date).to eq(Date.new(2026, 8, 20))
    expect(ci.Date_Issued).to eq(Date.new(2026, 8, 20))
    expect(ci.Date_Expires).to eq(Date.new(2027, 8, 20))
    expect(ci.Notify_Month).to eq("MARCH")
    expect(ci.Notify_Year).to eq(2027)
  end
end
