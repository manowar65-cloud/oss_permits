require "rails_helper"

RSpec.describe "Inspector dashboards", type: :request do
  include Warden::Test::Helpers

  let!(:setting) { create(:appsetting) }

  after { Warden.test_reset! }

  def submitted_plumbing
    create(:plumbing, Permit: "APP#{rand(1000..9999)}", status: 1, Description: "Submitted plumbing job")
  end

  def submitted_electric
    create(:electric, Permit: "APP#{rand(1000..9999)}", status: 1, Description: "Submitted electric job")
  end

  def submitted_building
    create(:building, Permit: "APP#{rand(1000..9999)}", status: 1, Description: "Submitted building job")
  end

  it "shows a submitted plumbing application on the plumbing inspector dashboard" do
    permit = submitted_plumbing
    login_as create(:user, :plumbing_inspector), scope: :user

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Inspector Dashboard")
    expect(response.body).to include(permit.Permit)
    expect(response.body).to include("Submitted plumbing job")
    expect(response.body).not_to include("No submitted permits")
    expect(response.body).to include("Review")
    expect(response.body).to include('class="btn btn-sm btn-outline-secondary permit_popup"')
  end

  it "shows a submitted plumbing application to a Gas inspector" do
    permit = submitted_plumbing
    login_as create(:user, :gas_inspector), scope: :user

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(permit.Permit)
  end

  it "shows a submitted plumbing application to a Plumbing/Gas inspector" do
    permit = submitted_plumbing
    login_as create(:user, name: "PG Inspector", roles: ["Plumbing/Gas"]), scope: :user

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(permit.Permit)
  end

  it "shows a submitted electric application on the electric inspector dashboard" do
    permit = submitted_electric
    login_as create(:user, :electric_inspector), scope: :user

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Inspector Dashboard")
    expect(response.body).to include(permit.Permit)
    expect(response.body).to include("Submitted electric job")
  end

  it "shows a submitted building application on the building inspector dashboard" do
    permit = submitted_building
    login_as create(:user, :building_inspector), scope: :user

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Inspector Dashboard")
    expect(response.body).to include(permit.Permit)
    expect(response.body).to include("Submitted building job")
  end

  it "does not list another trade's submitted application on the plumbing dashboard" do
    electric = submitted_electric
    login_as create(:user, :plumbing_inspector), scope: :user

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include(electric.Permit)
    expect(response.body).not_to include("Submitted electric job")
  end

  it "uses compact actions and labels a draft gas application as Gas" do
    permit = create(:plumbing, Permit: "APP6004", status: 0, Permit_Type: "Gas", Description: "Draft gas job")
    login_as create(:user, :plumbing_inspector), scope: :user

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Gas #APP6004")
    expect(response.body).to include("permit-item-actions")
    expect(response.body).to include("Draft gas job")
  end

  it "does not list a plumbing application on the electric dashboard" do
    plumbing = submitted_plumbing
    login_as create(:user, :electric_inspector), scope: :user

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include(plumbing.Permit)
    expect(response.body).not_to include("Submitted plumbing job")
  end

  it "links overdue documents so they can be opened" do
    Document.delete_all
    inspector = create(:user, :building_inspector)
    doc = create(
      :document,
      Inspector: inspector.name,
      Permit: "DOC-OPEN",
      Description: "Open this letter",
      Entry_Date: 40.days.ago.to_date,
      Final: false
    )
    login_as inspector, scope: :user

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Overdue Documents")
    expect(response.body).to include("DOC-OPEN")
    expect(response.body).to include("Open this letter")
    expect(response.body).to include(document_path(doc))
    expect(response.body).to include("permit-item-actions")
  end

  it "lists expired COs oldest first, not the whole set" do
    Cofo.delete_all
    inspector = create(:user, :building_inspector)
    oldest = create(:cofo, CONumber: "CO-A", Permit: "PA", Final: false, Date_Expires: Date.new(2010, 1, 1))
    create(:cofo, CONumber: "CO-B", Permit: "PB", Final: false, Date_Expires: Date.new(2012, 1, 1))
    create(:cofo, CONumber: "CO-C", Permit: "PC", Final: false, Date_Expires: Date.new(2014, 1, 1))
    create(:cofo, CONumber: "CO-D", Permit: "PD", Final: false, Date_Expires: Date.new(2016, 1, 1))
    create(:cofo, CONumber: "CO-E", Permit: "PE", Final: false, Date_Expires: Date.new(2018, 1, 1))
    create(:cofo, CONumber: "CO-F", Permit: "PF", Final: false, Date_Expires: Date.new(2024, 1, 1))
    create(:cofo, CONumber: "CO-OK", Permit: "POK", Final: false, Date_Expires: 1.year.from_now)
    login_as inspector, scope: :user

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Expired COs")
    expect(response.body).to include("CO-A")
    expect(response.body).to include(cofo_path(oldest))
    expect(response.body).to include("View all expired COs")
    expect(response.body).not_to include("CO-F")
    expect(response.body).not_to include("CO-OK")
    expect(response.body.index("CO-A")).to be < response.body.index("CO-B")
    expect(response.body.index("CO-B")).to be < response.body.index("CO-E")
  end

  it "lists expired CIs oldest first, not the whole set" do
    Certinspection.delete_all
    inspector = create(:user, :building_inspector)
    oldest = create(:certinspection, Permit: "CI-A", Date_Issued: Date.new(2009, 1, 1), Date_Expires: Date.new(2010, 1, 1), Description: "Oldest CI")
    create(:certinspection, Permit: "CI-B", Date_Issued: Date.new(2011, 1, 1), Date_Expires: Date.new(2012, 1, 1))
    create(:certinspection, Permit: "CI-C", Date_Issued: Date.new(2013, 1, 1), Date_Expires: Date.new(2014, 1, 1))
    create(:certinspection, Permit: "CI-D", Date_Issued: Date.new(2015, 1, 1), Date_Expires: Date.new(2016, 1, 1))
    create(:certinspection, Permit: "CI-E", Date_Issued: Date.new(2017, 1, 1), Date_Expires: Date.new(2018, 1, 1))
    create(:certinspection, Permit: "CI-F", Date_Issued: Date.new(2023, 1, 1), Date_Expires: Date.new(2024, 1, 1))
    create(:certinspection, Permit: "CI-OK", Date_Issued: Date.current, Date_Expires: 1.year.from_now)
    login_as inspector, scope: :user

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Expired CIs")
    expect(response.body).to include("CI-A")
    expect(response.body).to include(certinspection_path(oldest))
    expect(response.body).to include("View all expired CIs")
    expect(response.body).not_to include("CI-F")
    expect(response.body).not_to include("CI-OK")
    expect(response.body.index("CI-A")).to be < response.body.index("CI-B")
    expect(response.body.index("CI-B")).to be < response.body.index("CI-E")
  end

  def clear_fee_receipts
    Payment.delete_all
    [Electric, Building, Plumbing, Certinspection, Cofo, Miscreceipt].each do |model|
      next unless model.column_names.include?("Payment_Date")
      model.where.not(Payment_Date: nil).update_all(Payment_Date: nil)
    end
  end

  it "shows fee revenue on the inspector dashboard" do
    clear_fee_receipts
    electric = create(:electric, Permit: "E#{rand(10_000..99_999)}", Fee: 75, Payment_Date: Date.current)
    expect(electric.Fee.to_f).to eq(75.0)
    expect(FeeRevenue.snapshot(grain: "month", as_of: Date.current)[:current_total].to_f).to eq(75.0)
    login_as create(:user, :building_inspector), scope: :user

    get root_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Fee revenue")
    expect(response.body).to include("Month")
    expect(response.body).to include("$75.00")
    expect(response.body).to include("Compare two months")
    expect(response.body).to include("Compared with")
    expect(response.body).to match(/<select[^>]*name="fees_on"/)
    expect(response.body).to match(/<select[^>]*name="fees_vs"/)
    expect(response.body).to include("fee-revenue-card")
    expect(response.body.index("My Tasks")).to be < response.body.index("Fee revenue")

    get root_path, params: { fees: "week", fees_on: Date.current.to_s, fees_vs: 8.days.ago.to_date.to_s }
    expect(response.body).to include("Compare two weeks")
    expect(response.body).to include("$75.00")

    get root_path, params: { fees: "year", fees_on: "2010", fees_vs: "2009" }
    expect(response.body).to include("Compare two years")
    expect(response.body).to include('type="number"')
    expect(response.body).to include('value="2010"')
    expect(response.body).to include('max="'+Date.current.year.to_s+'"')
  end

  it "shows fee revenue on the manager dashboard" do
    clear_fee_receipts
    create(:electric, Permit: "E#{rand(10_000..99_999)}", Fee: 60, Payment_Date: Date.current)
    login_as create(:user, :manager), scope: :user

    get dashboard_index_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Fee revenue")
    expect(response.body).to include("$60.00")
    expect(response.body).to include("fee-revenue-card")
    expect(response.body.index("My Tasks") || response.body.index("Quick Actions")).to be < response.body.index("Fee revenue")
  end

  it "puts the inspections box above the permit status boxes" do
    inspector = create(:user, :building_inspector, name: "Top Inspector")
    create(
      :inspection,
      Inspector: "Top Inspector",
      Permit: "INSPTOP",
      permitType: "Building",
      InspectionType: "Final",
      PermitDescription: "Dashboard inspection",
      Pass: false,
      Fail: false,
      ApptStart: Time.zone.now.change(hour: 10)
    )
    login_as inspector, scope: :user

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("INSPTOP")
    expect(response.body).to include("Dashboard inspection")
    inspections_at = response.body.index(">Inspections<") || response.body.index("Inspections")
    drafts_at = response.body.index("Draft Applications")
    expect(inspections_at).to be_present
    expect(drafts_at).to be_present
    expect(inspections_at).to be < drafts_at
  end

  it "previews open permits instead of loading every issued permit" do
    inspector = create(:user, :building_inspector)
    6.times do |i|
      create(:building, Permit: "BO#{1000 + i}", status: 10, Description: "Issued building #{i}")
    end
    login_as inspector, scope: :user

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Open Permits")
    expect(response.body).to include("View all open permits")
    expect(response.body).to include("Issued building")
  end

  it "links open building permits as Building, not the form Permit_Type" do
    Building.where.not("Permit LIKE ?", "APP%").delete_all
    inspector = create(:user, :building_inspector)
    permit = create(
      :building,
      Permit: "BTYPE01",
      status: 10,
      Permit_Type: "Residential",
      Description: "Open residential"
    )
    login_as inspector, scope: :user

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Building #BTYPE01")
    expect(response.body).to include(permit_path(id: permit.id, Permit_Type: "Building"))
    expect(response.body).not_to include("Permit_Type=Residential")
  end
end

