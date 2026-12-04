require "rails_helper"

RSpec.describe "Inspection maps", type: :request do
  include Warden::Test::Helpers

  let(:inspector) { create(:user, :admin, name: "Map Inspector") }

  after { Warden.test_reset! }

  before { login_as inspector, scope: :user }

  it "does not require Redis for the Geocoder cache" do
    cache = Geocoder.config.cache
    expect { cache["geocoder-spec-key"] }.not_to raise_error if cache
    expect { cache["geocoder-spec-key"] = "ok" }.not_to raise_error if cache
  end

  it "renders a Leaflet marker from stored coordinates on show" do
    inspection = create(
      :inspection,
      Inspector: inspector.name,
      latitude: 42.5279,
      longitude: -70.9281,
      ApptLocation: "Main St",
      Street_Number: 100
    )

    get inspection_path(inspection)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("inspection-map")
    expect(response.body).to include("L.map")
    expect(response.body).to include("L.marker")
    expect(response.body).to include("42.5279")
    expect(response.body).to include("-70.9281")
  end

  it "geocodes a show inspection that has no coordinates and maps those coords" do
    inspection = create(
      :inspection,
      Inspector: inspector.name,
      latitude: nil,
      longitude: nil,
      ApptLocation: "Main St",
      Street_Number: 100
    )
    allow_any_instance_of(Inspection).to receive(:geocode) do |record|
      record.latitude = 42.1111
      record.longitude = -71.2222
    end

    get inspection_path(inspection)

    expect(response).to have_http_status(:ok)
    inspection.reload
    expect(inspection.latitude).to eq(42.1111)
    expect(inspection.longitude).to eq(-71.2222)
    expect(response.body).to include("42.1111")
    expect(response.body).to include("-71.2222")
    expect(response.body).to include("L.marker")
  end

  it "plots today's inspections that have coordinates" do
    create(
      :inspection,
      Inspector: inspector.name,
      ApptStart: Time.zone.now.change(hour: 10, min: 0, sec: 0),
      ApptEnd: Time.zone.now.change(hour: 11, min: 0, sec: 0),
      latitude: 42.4,
      longitude: -71.1,
      InspectionType: "Rough",
      ApptLocation: "Oak Ave"
    )

    get today_inspections_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("today-inspections-map")
    expect(response.body).to include("L.marker")
    expect(response.body).to include("42.4")
    expect(response.body).to include("-71.1")
  end

  it "does not blow up today's map when geocoding fails" do
    create(
      :inspection,
      Inspector: inspector.name,
      ApptStart: Time.zone.now.change(hour: 10, min: 0, sec: 0),
      ApptEnd: Time.zone.now.change(hour: 11, min: 0, sec: 0),
      latitude: nil,
      longitude: nil
    )
    allow_any_instance_of(Inspection).to receive(:geocode).and_raise(
      Redis::CannotConnectError, "Connection refused"
    )

    get today_inspections_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("today-inspections-map")
  end
end
