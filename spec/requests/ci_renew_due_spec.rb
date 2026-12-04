require "rails_helper"

RSpec.describe "Annual CI renewals", type: :request do
  include Warden::Test::Helpers

  after { Warden.test_reset! }

  def ensure_ci_numbers!
    if Permitnumber.exists?(1)
      Permitnumber.find(1).update!(
        cinumber: 5000,
        year: Date.today.strftime("%y")
      )
    else
      Permitnumber.create!(
        id: 1,
        electricnumber: 1000,
        buildingnumber: 2000,
        plumbingnumber: 3000,
        gasnumber: 4000,
        cinumber: 5000,
        utilnumber: 6000,
        conumber: 7000,
        year: Date.today.strftime("%y"),
        ticketnumber: 1,
        appnumber: 1
      )
    end
  end

  def pdf_plain_text(data)
    require "hexapdf"
    doc = HexaPDF::Document.new(io: StringIO.new(data))
    texts = []
    doc.pages.each do |page|
      processor = Class.new(HexaPDF::Content::Processor) do
        attr_reader :parts
        def initialize
          super
          @parts = []
        end
        def show_text(str)
          @parts << decode_text(str)
        end
        alias show_text_with_positioning show_text
      end.new
      page.process_contents(processor)
      texts.concat(processor.parts)
    end
    texts.join(" ")
  end

  before do
    Certinspection.delete_all
    Inspection.delete_all
    ensure_ci_numbers!
    create(:appsetting) unless Appsetting.exists?
  end

  it "creates a new unpaid CI from a prior-year certificate and prints a payment letter" do
    admin = create(:user, :admin)
    login_as admin, scope: :user
    month = Date.current.strftime("%B").upcase
    source = create(
      :certinspection,
      Permit: "OLDCI#{rand(1000..9999)}",
      Notify_Month: month,
      Notify_Year: 2012,
      Date_Issued: Date.new(2011, 8, 1),
      Date_Expires: Date.new(2012, 8, 1),
      Inspection_Date: Date.new(2011, 8, 15),
      Temp_Conditions: nil,
      LiqEntLicense: "NO",
      Owner: "Renew Owner",
      Fee: 125
    )
    source_issued = source.Date_Issued
    source_notify = source.Notify_Year

    expect {
      post renew_due_certinspections_path
    }.to change(Certinspection, :count).by(1)

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/pdf")
    text = pdf_plain_text(response.body)
    expect(text).to match(/fee/i)
    expect(text).to include("125")

    source.reload
    expect(source.Notify_Year).to eq(source_notify)
    expect(source.Date_Issued).to eq(source_issued)
    expect(source.Inspection_Date).to eq(Date.new(2011, 8, 15))
    expect(source.read_status).to eq(Certinspection.statuses[:closed])

    successor = Certinspection.where.not(id: source.id).order(:id).last
    expect(successor.Owner).to eq("Renew Owner")
    expect(successor.Source_Permit).to eq(source.Permit)
    expect(successor.Inspection_Date).to be_nil
    expect(successor.Date_Issued).to be_nil
    expect(successor.Date_Expires).to be_nil
    expect(successor.Payment_Date).to be_nil
    expect(successor.read_status).to eq(Certinspection.statuses[:payment_required])
    expect(Inspection.find_by(Permit: successor.Permit)).to be_nil
    expect(text).to include(successor.Permit)

    post renew_due_certinspections_path
    expect(response).to redirect_to(certinspections_path)
    expect(flash[:notice]).to eq("None due this month.")

    get certinspections_path
    expect(response.body).not_to include(renew_due_certinspections_path)

    get ci_letters_reports_path, params: { check: 1 }
    expect(JSON.parse(response.body)["due"]).to eq(true)
    get due_ci_report_reports_path, params: { check: 1 }
    expect(JSON.parse(response.body)["due"]).to eq(true)
    get ci_envelopes_reports_path, params: { check: 1 }
    expect(JSON.parse(response.body)["due"]).to eq(true)

    get due_ci_report_reports_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(successor.Permit)
    expect(response.body).to include("Created")
    expect(response.body).to include("Paid")
    expect(response.body).to include("Inspected")
    expect(response.body).to include("Completed")

    get ci_letters_reports_path
    expect(response).to have_http_status(:ok)
    letter = pdf_plain_text(response.body)
    expect(letter).to include(successor.Permit)
  end

  it "does not schedule a CI inspection until payment is recorded" do
    admin = create(:user, :admin)
    login_as admin, scope: :user
    month = Date.current.strftime("%B").upcase
    source = create(
      :certinspection,
      Permit: "PAYSRC1",
      Notify_Month: month,
      Notify_Year: 2011,
      Date_Issued: Date.new(2011, 1, 1),
      Inspection_Date: Date.new(2011, 1, 2)
    )
    successor = source.renew!(permit_number: "PAYNEW1")

    get new_inspection_path(MyPermit: successor.Permit, Permit_Type: "CI")
    expect(response).to redirect_to(certinspection_path(successor))
    expect(flash[:alert]).to match(/payment/i)

    get certinspection_path(successor)
    expect(response.body).not_to include("New CI Inspection")

    successor.update_columns(Payment_Date: Date.current, status: Certinspection.statuses[:paid])
    get certinspection_path(successor)
    expect(response.body).to include("New CI Inspection")

    get new_inspection_path(MyPermit: successor.Permit, Permit_Type: "CI")
    expect(response).to have_http_status(:ok)
  end

  it "issues the new CI after a passed Final and closes the prior certificate" do
    admin = create(:user, :admin)
    login_as admin, scope: :user
    ci = create(
      :certinspection,
      Permit: "FINALCI1",
      Notify_Month: "MARCH",
      Notify_Year: Date.current.year,
      Date_Issued: Date.new(2011, 3, 1),
      Date_Expires: Date.new(2012, 3, 15),
      Inspection_Date: nil,
      Payment_Date: Date.current
    )
    ci.update_columns(status: Certinspection.statuses[:paid])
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
    expect(ci.read_status).to eq(Certinspection.statuses[:issued])
  end

  it "skips a CI that still has no parcel and continues the batch" do
    admin = create(:user, :admin)
    login_as admin, scope: :user
    month = Date.current.strftime("%B").upcase
    create(
      :certinspection,
      Permit: "NOPARCEL1",
      Notify_Month: month,
      Notify_Year: 2011,
      Date_Issued: Date.new(2011, 1, 1),
      Inspection_Date: Date.new(2011, 1, 2),
      Street_Name: "NOWHERE RD",
      Street_Number: 9999,
      Parcel: "TMP-1"
    ).update_columns(Parcel: nil)
    good = create(
      :certinspection,
      Permit: "HASPARCEL1",
      Notify_Month: month,
      Notify_Year: 2012,
      Date_Issued: Date.new(2012, 1, 1),
      Inspection_Date: Date.new(2012, 1, 2),
      Owner: "Good Owner",
      Temp_Conditions: nil,
      LiqEntLicense: "NO"
    )

    expect {
      post renew_due_certinspections_path
    }.to change(Certinspection, :count).by(1)

    expect(response).to have_http_status(:ok)
    expect(response.body).to start_with("%PDF")
    expect(Certinspection.find_by(Source_Permit: good.Permit)).to be_present
    expect(Certinspection.find_by(Source_Permit: "NOPARCEL1")).to be_nil
  end

  it "deactivates a closed business so it is not renewed" do
    admin = create(:user, :admin)
    login_as admin, scope: :user
    month = Date.current.strftime("%B").upcase
    source = create(
      :certinspection,
      Permit: "SHUT1",
      Notify_Month: month,
      Notify_Year: 2012,
      Date_Issued: Date.new(2012, 1, 1),
      Inspection_Date: Date.new(2012, 1, 2)
    )

    post deactivate_certinspection_path(source), params: { notes: "Business closed" }
    expect(response).to redirect_to(certinspection_path(source))
    expect(source.reload.inactive?).to eq(true)
    expect(source.status_histories.last.change_reason).to eq("Business closed")

    expect {
      post renew_due_certinspections_path
    }.not_to change(Certinspection, :count)
    expect(response).to redirect_to(certinspections_path)
  end

  it "requires a note to deactivate a CI and shows that note on the certificate" do
    admin = create(:user, :admin)
    login_as admin, scope: :user
    source = create(:certinspection, Permit: "NOTECI1", Date_Issued: Date.new(2012, 1, 1))

    post deactivate_certinspection_path(source), params: { notes: "" }
    expect(source.reload.inactive?).to eq(false)
    expect(flash[:alert]).to match(/note/i)

    post deactivate_certinspection_path(source), params: { notes: "Sold the building" }
    expect(source.reload.inactive?).to eq(true)
    get certinspection_path(source)
    expect(response.body).to include("Sold the building")
  end

  it "lets a building inspector close a CI with a note" do
    inspector = create(:user, :building_inspector)
    login_as inspector, scope: :user
    source = create(:certinspection, Permit: "INSPCI1", Date_Issued: Date.new(2012, 1, 1))

    get certinspection_path(source)
    expect(response.body).to include("Close / deactivate")
    post deactivate_certinspection_path(source), params: { notes: "Vacant storefront" }
    expect(response).to redirect_to(certinspection_path(source))
    expect(source.reload.inactive?).to eq(true)
  end

  it "shows the batch button on the CI index for clerks" do
    clerk = create(:user, :clerk)
    login_as clerk, scope: :user
    create(
      :certinspection,
      Notify_Month: Date.current.strftime("%B").upcase,
      Notify_Year: Date.current.year - 1,
      Date_Issued: Date.current - 1.year,
      Inspection_Date: Date.current - 1.year
    )

    get certinspections_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Create this month")
    expect(response.body).to include(renew_due_certinspections_path)
  end

  it "lets a building inspector open View CI PDF from the show menu" do
    inspector = create(:user, :building_inspector)
    login_as inspector, scope: :user
    ci = create(:certinspection, Temp_Conditions: nil, LiqEntLicense: "NO")

    get certinspection_path(ci)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("View CI PDF")
    expect(response.body).to include("certtype=CI")
    expect(response.body).not_to include("Edit CI")

    get certificate_certinspection_path(ci, view: "PDF", certtype: "CI")
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/pdf")
    expect(response.body).to start_with("%PDF")
  end
end
