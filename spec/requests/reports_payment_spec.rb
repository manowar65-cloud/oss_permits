require "rails_helper"

RSpec.describe "Reports staff payment", type: :request do
  include Warden::Test::Helpers

  after { Warden.test_reset! }

  it "lets a clerk open the payments and receipts page" do
    clerk = create(:user, :clerk)
    login_as clerk, scope: :user
    create(:appsetting) unless Appsetting.exists?

    get reports_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Receipts")
    expect(response.body).to include("Miscellaneous receipt")
    expect(response.body).to include("Payment report")
    expect(response.body).not_to include("Receive payment")
    expect(response.body).not_to include(enter_payment_reports_path)
    expect(response.body).to include(enter_misc_receipt_reports_path)
    expect(response.body).to include('data-turbo="false"')
    expect(response.body).not_to include("formtarget")
    expect(response.body).not_to include("layouts/header")
    expect(response.body).to include('name="from[year]"')
    expect(response.body).to include('min="1980"')
    expect(response.body).to include("max=\"#{Date.current.year}\"")
    expect(response.body).to include("Type the year")
  end

  it "lists receipts for a typed year such as 2010" do
    clerk = create(:user, :clerk)
    login_as clerk, scope: :user
    create(:appsetting) unless Appsetting.exists?
    clear_receipts
    old = create(:electric, Permit: "E#{rand(10_000..99_999)}", Fee: 12, Payment_Date: Date.new(2010, 3, 15))

    get daily_receipts_reports_path, params: {
      from: { year: "2010", month: "01", day: "01" },
      to: { year: "2010", month: "12", day: "31" },
      view: "Screen"
    }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(old.Permit)
    expect(response.body).to include("2010")
  end

  it "records a check payment date on an electric permit" do
    clerk = create(:user, :clerk)
    login_as clerk, scope: :user
    electric = create(:electric, Permit: "E#{rand(10_000..99_999)}", Fee: 50)

    post enter_payment_reports_path, params: {
      paymentdate: { year: "2023", month: "01", day: "01" },
      permittype: "1",
      permit: electric.Permit,
      check: "123"
    }

    expect(response).to redirect_to(reports_path)
    electric.reload
    expect(electric.Payment_Date).to eq(Date.new(2023, 1, 1))
    expect(electric.Check_Number).to eq(123)
  end

  it "creates a miscellaneous receipt for a clerk" do
    clerk = create(:user, :clerk)
    login_as clerk, scope: :user
    create(:appsetting) unless Appsetting.exists?
    allow_any_instance_of(ReportsController).to receive(:print_files) { |controller| controller.head :ok }

    expect {
      post enter_misc_receipt_reports_path, params: {
        Entry_Date: { year: "2023", month: "01", day: "01" },
        Name: "Test Name",
        Street_Name: "Test St",
        Check_Number: "123",
        Description: "Test Desc",
        Street_Number: "123",
        Fee: "100.00"
      }
    }.to change(Miscreceipt, :count).by(1)

    receipt = Miscreceipt.order(:id).last
    expect(receipt.Name).to eq("Test Name")
    expect(receipt.Fee.to_f).to eq(100.0)
    expect(receipt.Street_Number).to eq(123)
    expect(receipt.Payment_Date).to eq(Date.new(2023, 1, 1))
  end

  it "lists receipts on screen for a date range and exports CSV and PDF" do
    clerk = create(:user, :clerk)
    login_as clerk, scope: :user
    create(:appsetting) unless Appsetting.exists?
    electric = create(:electric, Permit: "E#{rand(10_000..99_999)}", Fee: 40, Payment_Date: Date.new(2026, 8, 15))
    create(:payment, :completed, :cash, paymentable: electric, amount: 55, processed_at: Time.zone.parse("2026-08-16 10:00"), user: clerk)

    range = {
      from: { year: "2026", month: "08", day: "15" },
      to: { year: "2026", month: "08", day: "16" }
    }

    get daily_receipts_reports_path, params: range.merge(view: "Screen")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(electric.Permit)
    expect(response.body).to include("55")

    get daily_receipts_reports_path, params: range.merge(view: "CSV")
    expect(response.media_type).to include("csv")
    expect(response.headers["Content-Disposition"]).to include("attachment")
    expect(response.body).to include(electric.Permit)
    expect(response.body).to include("Total")

    get daily_receipts_reports_path, params: range.merge(view: "PDF")
    expect(response.body[0, 4]).to eq("%PDF")
    expect(response.headers["Content-Disposition"]).to include("attachment")
  end

  def clear_receipts
    Payment.delete_all
    [Electric, Building, Plumbing, Certinspection, Cofo, Miscreceipt].each do |model|
      next unless model.column_names.include?("Payment_Date")
      model.where.not(Payment_Date: nil).update_all(Payment_Date: nil)
    end
  end

  it "paginates the on-screen receipts list and keeps the year total" do
    clerk = create(:user, :clerk)
    login_as clerk, scope: :user
    create(:appsetting) unless Appsetting.exists?
    clear_receipts
    first = create(:electric, Permit: "E#{rand(10_000..99_999)}", Fee: 10, Payment_Date: Date.new(2026, 1, 2))
    last = create(:building, Permit: "B#{rand(10_000..99_999)}", Fee: 20, Payment_Date: Date.new(2026, 6, 15))
    allow_any_instance_of(ReportsController).to receive(:paginate_receipt_rows).and_wrap_original do |method, rows, **|
      method.call(rows, limit: 1)
    end

    range = {
      from: { year: "2026", month: "01", day: "01" },
      to: { year: "2026", month: "12", day: "31" },
      view: "Screen"
    }

    get daily_receipts_reports_path, params: range
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(first.Permit)
    expect(response.body).not_to include(last.Permit)
    expect(response.body).to include("$30.00")
    expect(response.body).to include("January 2026")
    expect(response.body).to include("June 2026")
    expect(response.body).to include("page=2")

    get daily_receipts_reports_path, params: range.merge(page: 2)
    expect(response.body).to include(last.Permit)
    expect(response.body).not_to include(first.Permit)
  end

  it "puts monthly totals on the receipts PDF" do
    clerk = create(:user, :clerk)
    login_as clerk, scope: :user
    create(:appsetting) unless Appsetting.exists?
    clear_receipts
    create(:electric, Permit: "E#{rand(10_000..99_999)}", Fee: 40, Payment_Date: Date.new(2026, 1, 10))
    create(:building, Permit: "B#{rand(10_000..99_999)}", Fee: 90, Payment_Date: Date.new(2026, 2, 5))

    get daily_receipts_reports_path, params: {
      from: { year: "2026", month: "01", day: "01" },
      to: { year: "2026", month: "02", day: "28" },
      view: "PDF"
    }
    expect(response.body[0, 4]).to eq("%PDF")
    text = pdf_receipt_text(response.body)
    expect(text).to include("Totals by month")
    expect(text).to include("January 2026")
    expect(text).to include("February 2026")
    expect(text).to include("Grand total")
    expect(text).to include("$40.00")
    expect(text).to include("$90.00")
    expect(text).to include("$130.00")
  end

  def pdf_receipt_text(data)
    require "hexapdf"
    doc = HexaPDF::Document.new(io: StringIO.new(data))
    parts = []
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
      parts.concat(processor.parts)
    end
    parts.join(" ")
  end
end
