require "rails_helper"

RSpec.describe "CI due letters and envelopes", type: :request do
  include Warden::Test::Helpers

  let(:admin) { create(:user, :admin) }

  after { Warden.test_reset! }

  before do
    login_as admin, scope: :user
    Certinspection.delete_all
  end

  it "returns JSON none-due for letters and envelopes without opening a PDF" do
    get ci_letters_reports_path, params: { check: 1 }
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["due"]).to eq(false)
    expect(body["message"]).to match(/none due this month/i)

    get ci_envelopes_reports_path, params: { check: 1 }
    expect(JSON.parse(response.body)["due"]).to eq(false)
  end

  it "redirects HTML visits with an on-page notice when none are due" do
    get ci_letters_reports_path
    expect(response).to redirect_to(root_path)
    expect(flash[:notice]).to eq("None due this month.")

    get ci_envelopes_reports_path
    expect(response).to redirect_to(root_path)
    expect(flash[:notice]).to eq("None due this month.")
  end

  it "keeps the CI due-check download flag outside the fetch callback" do
    js = Rails.root.join("app/assets/javascripts/application.js").read
    expect(js).to include("var download = this.classList.contains('ci_due_download')")
    expect(js).not_to match(/then\(function\(data\) \{[\s\S]*this\.classList\.contains\('ci_due_download'\)/)
  end

  it "uses a same-page check class on the CI due menu, not a report popup" do
    get dashboard_index_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("ci_due_check")
    expect(response.body).to include("ci_due_download")
    expect(response.body).to include("appNoticeModal")
    expect(response.body).not_to match(/ci_letters_reports[^"]*class="[^"]*report_popup/)
    expect(response.body).not_to match(/ci_envelopes_reports[^"]*class="[^"]*report_popup/)
    expect(response.body).not_to match(/due_ci_report[^"]*class="[^"]*report_popup/)
    expect(response.body).not_to match(/expired_co_report[^"]*class="[^"]*report_popup/)
  end

  it "checks the CI report the same way and downloads CSV when something is due" do
    get due_ci_report_reports_path, params: { check: 1 }
    expect(JSON.parse(response.body)["due"]).to eq(false)

    get due_ci_report_reports_path
    expect(response).to redirect_to(root_path)
    expect(flash[:notice]).to eq("None due this month.")

    create(
      :certinspection,
      Notify_Month: Time.current.strftime("%B").upcase,
      Notify_Year: Time.current.year,
      Owner: "Due Owner",
      Permit: "CIDUE#{rand(1000..9999)}"
    )
    get due_ci_report_reports_path, params: { check: 1 }
    expect(JSON.parse(response.body)["due"]).to eq(true)

    get due_ci_report_reports_path
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("text/csv")
    expect(response.body).to include("Due CI Report")
    expect(response.body).to include("Due Owner")
    expect(response.body).to include("Not created")
    expect(response.body).to include("Status")
  end

  it "still prints letters and the report after this month's CIs are created" do
    create(:appsetting)
    month = Time.current.strftime("%B").upcase
    source = create(
      :certinspection,
      Notify_Month: month,
      Notify_Year: Time.current.year - 1,
      Owner: "Prior Owner",
      Permit: "CIPRI#{rand(1000..9999)}",
      Date_Issued: Date.current - 1.year
    )
    clone = source.renew!(permit_number: "CINEW#{rand(1000..9999)}")

    get due_ci_report_reports_path, params: { check: 1 }
    expect(JSON.parse(response.body)["due"]).to eq(true)
    get due_ci_report_reports_path
    expect(response.body).to include(clone.Permit)
    expect(response.body).to include("Created")
    expect(response.body).not_to match(/#{source.Permit},/)

    get ci_letters_reports_path
    expect(response).to have_http_status(:ok)
    text = pdf_plain_text(response.body)
    expect(text).to include(clone.Permit)
    expect(text).to match(/fee/i)
  end

  it "prints a letter to the parcel owner, not a dump of CI columns" do
    create(:appsetting)
    parcel = create(
      :assessor,
      OWNER_NAME_1: "Erin Sparks",
      MAILING_ADDRESS_1: "PO Box 12",
      CITY: "Peabody",
      STATE_OR_COUNTRY: "MA",
      ZIP_CODE: "01960"
    )
    ci = create(
      :certinspection,
      assessor: parcel,
      Parcel: parcel.ACCOUNT_NO,
      Notify_Month: Time.current.strftime("%B").upcase,
      Notify_Year: Time.current.year,
      Owner: "Stale Owner",
      Street_Name: "BROOKSBY VILLAGE DR",
      Street_Number: 200,
      Permit: "CILET#{rand(1000..9999)}"
    )

    get ci_letters_reports_path
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("application/pdf")
    text = pdf_plain_text(response.body)
    expect(text).to include("Erin Sparks")
    expect(text).to include("PO Box 12")
    expect(text).to include("Permit #{ci.Permit}")
    expect(text).to include("No. 10 window envelope")
    expect(text).not_to include("STORY1")
    expect(text).not_to include("Stale Owner")
  end

  it "prints an envelope with the parcel mailing address" do
    create(:appsetting)
    parcel = create(
      :assessor,
      OWNER_NAME_1: "Erin Sparks",
      MAILING_ADDRESS_1: "PO Box 12",
      CITY: "Peabody",
      STATE_OR_COUNTRY: "MA",
      ZIP_CODE: "01960"
    )
    create(
      :certinspection,
      assessor: parcel,
      Parcel: parcel.ACCOUNT_NO,
      Notify_Month: Time.current.strftime("%B").upcase,
      Notify_Year: Time.current.year,
      Owner: "Stale Owner",
      Permit: "CIENV#{rand(1000..9999)}"
    )

    get ci_envelopes_reports_path
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("application/pdf")
    width, height = pdf_page_size(response.body)
    expect(width).to be_within(2).of(684)
    expect(height).to be_within(2).of(297)
    text = pdf_plain_text(response.body)
    expect(text).to include("Erin Sparks")
    expect(text).to include("PO Box 12")
    expect(text).not_to include("Stale Owner")
  end

  it "downloads the expired CO report in this window" do
    get dashboard_index_path
    expect(response.body).to include("expired_co_report")
    expect(response.body).not_to match(/expired_co_report[^"]*class="[^"]*report_popup/)

    create(:cofo, Final: false, Date_Expires: 1.day.ago, CONumber: "COEXP1", Permit: "P-EXP")
    get expired_co_report_reports_path
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("text/csv")
    expect(response.body).to include("Expired C of O Report")
    expect(response.body).to include("COEXP1")
  end

  def pdf_page_size(data)
    require "hexapdf"
    doc = HexaPDF::Document.new(io: StringIO.new(data))
    box = doc.pages.first.box(:media)
    [box.width, box.height]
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
end
