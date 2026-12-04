require "rails_helper"

RSpec.describe "Certificate inspection edit", type: :request do
  include Warden::Test::Helpers

  after { Warden.test_reset! }

  it "saves a changed expiry date and notify year on edit" do
    admin = create(:user, :admin)
    login_as admin, scope: :user
    ci = create(
      :certinspection,
      Date_Issued: Date.new(2025, 8, 1),
      Date_Expires: Date.new(2026, 8, 1),
      Notify_Month: "AUGUST",
      Notify_Year: 2026
    )

    patch certinspection_path(ci), params: {
      certinspection: {
        Date_Expires: "2027-03-15",
        Notify_Month: "MARCH",
        Notify_Year: "2027"
      }
    }

    expect(response).to redirect_to(certinspection_path(ci))
    ci.reload
    expect(ci.Date_Expires).to eq(Date.new(2027, 3, 15))
    expect(ci.Notify_Month).to eq("MARCH")
    expect(ci.Notify_Year).to eq(2027)
  end

  it "renders an Update form that posts PATCH to the CI" do
    admin = create(:user, :admin)
    login_as admin, scope: :user
    ci = create(:certinspection)

    get edit_certinspection_path(ci)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Update")
    expect(response.body).to include(certinspection_path(ci))
    expect(response.body).to include('name="_method"')
    expect(response.body).to match(/value="patch"/i)
  end
end
