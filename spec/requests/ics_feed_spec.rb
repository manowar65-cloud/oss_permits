require "rails_helper"

RSpec.describe "ICS inspection feed", type: :request do
  include Warden::Test::Helpers

  after { Warden.test_reset! }

  let(:inspector) { create(:user, :electric_inspector) }
  let!(:inspection) do
    create(:inspection, Inspector: inspector.name, ApptStart: 1.day.from_now, ApptEnd: 1.day.from_now + 1.hour)
  end

  it "serves the calendar without a session when the user token is valid" do
    get feed_inspections_path(feed: inspector.id, code: inspector.ics_feed_token)
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/calendar")
    expect(response.body).to include("BEGIN:VCALENDAR")
    expect(response.body).to include(inspection.InspectionType)
  end

  it "rejects a missing token without a session" do
    get feed_inspections_path(feed: inspector.id)
    expect(response).to have_http_status(:forbidden)
  end

  it "rejects another user's token" do
    other = create(:user, :building_inspector)
    get feed_inspections_path(feed: inspector.id, code: other.ics_feed_token)
    expect(response).to have_http_status(:forbidden)
  end

  it "rejects the shared ICS_FEED_SECRET even if set" do
    previous = ENV["ICS_FEED_SECRET"]
    ENV["ICS_FEED_SECRET"] = "shared-legacy-secret"
    get feed_inspections_path(feed: inspector.id, code: "shared-legacy-secret")
    expect(response).to have_http_status(:forbidden)
  ensure
    ENV["ICS_FEED_SECRET"] = previous
  end

  it "invalidates the old calendar URL after the token is rotated" do
    login_as inspector, scope: :user
    old_token = inspector.ics_feed_token
    post rotate_ics_feed_token_user_path(inspector)
    expect(response).to redirect_to(user_path(inspector))
    logout(:user)

    get feed_inspections_path(feed: inspector.id, code: old_token)
    expect(response).to have_http_status(:forbidden)

    inspector.reload
    get feed_inspections_path(feed: inspector.id, code: inspector.ics_feed_token)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("BEGIN:VCALENDAR")
  end

  it "still requires a session for the inspections index" do
    get inspections_path
    expect(response).to redirect_to(new_user_session_path)
  end
end
