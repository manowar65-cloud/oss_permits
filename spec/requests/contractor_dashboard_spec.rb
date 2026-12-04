require "rails_helper"

RSpec.describe "Contractor dashboard permits", type: :request do
  include Warden::Test::Helpers

  let(:license) { rand(700_000..799_999) }
  let(:prefix) { "D#{rand(100..999)}" }
  let(:contractor) do
    create(
      :contractor,
      :online_access,
      LicenseNumber: license.to_s,
      LicenseClass: "Master Electrician",
      LicenseType: "Electric",
      Name: "Dashboard Contractor"
    )
  end

  def create_open_mix
    3.times do |i|
      create(:electric, Permit: "#{prefix}E#{i}", status: 10, License_Number: license, License_Class: "Master Electrician", Description: "E #{i}")
    end
    2.times do |i|
      create(:plumbing, Permit: "#{prefix}P#{i}", status: 10, Permit_Type: "Plumbing", Plumber_License_Number: license.to_s, Description: "P #{i}")
    end
    create(:plumbing, Permit: "#{prefix}G0", status: 10, Permit_Type: "Gas", Plumber_License_Number: license.to_s, Description: "G 0")
    2.times do |i|
      create(:building, Permit: "#{prefix}B#{i}", status: 10, Contractor_License: license.to_s, Description: "B #{i}")
    end
  end

  after { Warden.test_reset! }

  describe "GET /contractor/dashboard" do
    it "shows the full open count, previews five items, and links to permits/index" do
      create_open_mix
      login_as contractor, scope: :contractor

      get contractor_dashboard_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Open Permits")
      expect(response.body).to include("View all Electric (3)")
      expect(response.body).to include("View all Building (2)")
      expect(response.body).to include("View all Plumbing (2)")
      expect(response.body).to include("View all Gas (1)")
      expect(response.body).to include("Permit_Type=Electric")
      expect(response.body).to include("Permit_Type=Building")
      expect(response.body).to include("Permit_Type=Plumbing")
      expect(response.body).to include("Permit_Type=Gas")
      expect(response.body).not_to include("/contractor/permits")
      expect(response.body).to include('href="/permits?Permit_Type=Electric"')
      expect(response.body).to include('href="/permits?Permit_Type=Building"')
      expect(response.body).to include('href="/permits?Permit_Type=Plumbing"')
      expect(response.body).to include('href="/permits?Permit_Type=Gas"')
      listed = response.body.scan(/##{Regexp.escape(prefix)}[EPBG]\d/)
      expect(listed.size).to eq(5)
    end

    it "redirects visitors to contractor login" do
      get contractor_dashboard_path
      expect(response).to redirect_to(new_contractor_session_path)
    end

    it "does not register a second window.open handler in layouts_application.js" do
      js = Rails.root.join("app/assets/javascripts/layouts_application.js").read
      expect(js).not_to include("window.open(this.href")
    end

    it "starts a new permit from parcel search, not a typeless new permit" do
      login_as contractor, scope: :contractor
      get contractor_dashboard_path

      expect(response.body).to include("Quick Actions")
      expect(response.body).to include("New Permit from Parcel")
      expect(response.body).to include(assessors_path)
      expect(response.body).to include("New Permit From Bldg Permit")
      expect(response.body).to include("Permit_Type=Building")
      expect(response.body).to include("start=Electric")
      expect(response.body).not_to include("Start from a parcel")
      expect(response.body).not_to include("Create New Permit")
      expect(response.body).not_to match(/href="\/permits\/new"/)
      expect(response.body).not_to include("Schedule Inspection")
      expect(response.body).not_to include(new_inspection_path)
    end

    it "does not offer New Permit From Bldg Permit to a building contractor" do
      builder = create(
        :contractor,
        :online_access,
        LicenseNumber: "CS#{rand(10000..99999)}",
        LicenseClass: "Construction Supervisor",
        LicenseType: "Building"
      )
      login_as builder, scope: :contractor
      get contractor_dashboard_path

      expect(response.body).to include("New Permit from Parcel")
      expect(response.body).not_to include("New Permit From Bldg Permit")
    end
  end

  describe "staff dashboard Quick Actions" do
    it "uses permit indexes, not /building /electric /plumbing" do
      login_as create(:user, :admin), scope: :user
      get dashboard_index_path

      expect(response.body).to include("Quick Actions")
      expect(response.body).to include(permits_path(Permit_Type: "Building"))
      expect(response.body).to include(permits_path(Permit_Type: "Electric"))
      expect(response.body).to include(permits_path(Permit_Type: "Plumbing"))
      expect(response.body).not_to include('href="/building"')
      expect(response.body).not_to include('href="/electric"')
      expect(response.body).not_to include('href="/plumbing"')
      expect(response.body).not_to include("Create New Permit")
      expect(response.body).not_to include("Schedule Inspection")
    end

    it "does not show Create New Permit or Schedule Inspection to inspectors" do
      login_as create(:user, :electric_inspector), scope: :user
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("Create New Permit")
      expect(response.body).not_to include("Schedule Inspection")
    end
  end

  describe "Permits menu type indexes" do
    %w[Electric Building Plumbing Gas].each do |type|
      it "opens #{type} Index on /permits?Permit_Type=#{type}, not the dashboard" do
        login_as contractor, scope: :contractor
        get contractor_dashboard_path
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(%(href="/permits?Permit_Type=#{type}"))

        get permits_path(Permit_Type: type)
        expect(response).to have_http_status(:ok)
        expect(request.path).to eq(permits_path)
        expect(response.body).to include("#{type} Permits")
        expect(response.body).to include("permit-type-header")
      end
    end
  end

  describe "GET /contractor/permits" do
    it "redirects to the existing permits index" do
      login_as contractor, scope: :contractor

      get contractor_permits_path(filter: "open")

      expect(response).to redirect_to(permits_path(Permit_Type: "Electric", open: 1))
    end
  end

  describe "GET /permits?open=1 for contractors" do
    it "lists the contractor's open electric permits on the regular index" do
      create_open_mix
      login_as contractor, scope: :contractor

      get permits_path(open: 1, Permit_Type: "Electric")

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Electric Permits")
      expect(response.body).to include("open permits")
      expect(response.body).to include("#{prefix}E0")
      expect(response.body).to include("#{prefix}E1")
      expect(response.body).to include("#{prefix}E2")
      expect(response.body).not_to include("#{prefix}P0")
      expect(response.body).not_to include("#{prefix}B0")
      expect(response.body).not_to include("#{prefix}G0")
    end

    it "lists only gas permits on Permit_Type=Gas" do
      create_open_mix
      login_as contractor, scope: :contractor

      get permits_path(open: 1, Permit_Type: "Gas")

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Gas Permits")
      expect(response.body).to include("#{prefix}G0")
      expect(response.body).not_to include("#{prefix}P0")
      expect(response.body).not_to include("#{prefix}E0")
    end

    it "does not list another contractor's permits" do
      create(:electric, Permit: "#{prefix}XX", status: 10, License_Number: license + 9, License_Class: "Master Electrician")
      login_as contractor, scope: :contractor

      get permits_path(open: 1, Permit_Type: "Electric")

      expect(response.body).not_to include("#{prefix}XX")
    end
  end

  describe "GET /permits?open=1 for staff" do
    it "returns success for an electric inspector" do
      inspector = create(:user, :electric_inspector)
      create(:electric, Permit: "S#{rand(10000..99999)}", status: 10)
      login_as inspector, scope: :user

      get permits_path(open: 1, Permit_Type: "Electric")

      expect(response).to have_http_status(:ok)
    end
  end

  describe "GET /contractor/dashboard inspections" do
    it "lists the contractor's scheduled inspections" do
      permit = create(:electric, Permit: "#{prefix}E9", status: 10, License_Number: license, License_Class: "Master Electrician")
      create(
        :inspection,
        Permit: permit.Permit,
        permitType: "Electric",
        Inspector: "Any Inspector",
        Pass: false,
        Fail: false,
        ApptStart: 2.days.from_now,
        ApptEnd: 2.days.from_now + 1.hour,
        PermitDescription: "Rough-in visit"
      )
      login_as contractor, scope: :contractor
      get contractor_dashboard_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Inspections")
      expect(response.body).to include(permit.Permit)
      expect(response.body).to include("Rough-in visit")
    end

    it "lists a recently completed inspection with a Passed status" do
      permit = create(:electric, Permit: "#{prefix}ED", status: 10, License_Number: license, License_Class: "Master Electrician")
      create(
        :inspection,
        Permit: permit.Permit,
        permitType: "Electric",
        Pass: true,
        Fail: false,
        ApptStart: 1.day.ago,
        PermitDescription: "Finished inspection"
      )
      login_as contractor, scope: :contractor
      get contractor_dashboard_path

      expect(response.body).to include("Finished inspection")
      expect(response.body).to include("Passed")
    end
  end

  describe "GET /dashboard/index for inspectors" do
    it "lists scheduled inspections assigned to the inspector" do
      inspector = create(:user, :electric_inspector, name: "Pat Inspector")
      create(
        :inspection,
        Permit: "EINS01",
        permitType: "Electric",
        Inspector: "Pat Inspector",
        Pass: false,
        Fail: false,
        ApptStart: 1.day.from_now,
        PermitDescription: "Service inspection"
      )
      login_as inspector, scope: :user
      get dashboard_index_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Inspections")
      expect(response.body).to include("EINS01")
      expect(response.body).to include("Service inspection")
      expect(response.body).to match(/Scheduled|Today/)
    end

    it "lists payment-required permits in the Approved/Payment box" do
      inspector = create(:user, :electric_inspector)
      create(:electric, Permit: "APP8801", status: 8, Description: "Awaiting payment")
      login_as inspector, scope: :user

      get dashboard_index_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Approved/Payment")
      expect(response.body).to include("APP8801")
      expect(response.body).to include("Awaiting payment")
    end

    it "shows a view-all link when submitted applications exceed the preview" do
      inspector = create(:user, :electric_inspector)
      prefix = "APP#{rand(80_000..89_999)}"
      6.times do |i|
        create(:electric, Permit: "#{prefix}#{i}", status: 1, Description: "Submitted #{i}")
      end
      login_as inspector, scope: :user

      get dashboard_index_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to match(/View all submitted \(\d+\)/)
      expect(response.body).to include("status=submitted")
      expect(response.body).to include("#{prefix}0")
    end
  end

  describe "draft application Edit popup" do
    def draft_edit_link(html)
      Nokogiri::HTML(html).css("a").find { |a| a.text.strip == "Edit" && a["href"].to_s.include?("/edit") }
    end

    it "opens contractor dashboard draft Edit in a permit popup" do
      create(
        :electric,
        Permit: "APP#{prefix}D1",
        status: 0,
        License_Number: license,
        License_Class: "Master Electrician",
        Description: "Draft popup contractor"
      )
      login_as contractor, scope: :contractor

      get contractor_dashboard_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Draft Applications")
      edit = draft_edit_link(response.body)
      expect(edit).to be_present
      expect(edit["class"]).to include("permit_popup")
    end

    it "opens staff dashboard draft Edit in a permit popup" do
      inspector = create(:user, :electric_inspector)
      create(
        :electric,
        Permit: "APP#{rand(90_000..99_999)}",
        status: 0,
        Description: "Draft popup staff",
        created_by: inspector.email
      )
      login_as inspector, scope: :user

      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Draft Applications")
      edit = draft_edit_link(response.body)
      expect(edit).to be_present
      expect(edit["class"]).to include("permit_popup")
    end
  end
end
