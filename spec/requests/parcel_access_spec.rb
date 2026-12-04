require "rails_helper"

RSpec.describe "Parcel show and edit", type: :request do
  include Warden::Test::Helpers

  let(:admin) { create(:user, :admin) }
  let(:parcel) { create(:assessor) }

  after { Warden.test_reset! }

  before { login_as admin, scope: :user }

  it "shows a parcel that has blank notes and mailing fields" do
    get assessor_path(parcel)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Parcel Details")
    expect(response.body).to include(parcel.ACCOUNT_NO)
    expect(response.body).to include(parcel.OWNER_NAME_1)
  end

  it "opens the edit form from the index edit URL" do
    get "/assessors/edit/#{parcel.ACCOUNT_NO}"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Edit Parcel")
    expect(response.body).to include(parcel.ACCOUNT_NO)
  end

  it "opens the RESTful edit page" do
    get edit_assessor_path(parcel)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Edit Parcel")
  end
end
