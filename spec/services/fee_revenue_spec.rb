require "rails_helper"

RSpec.describe FeeRevenue do
  def clear_receipts
    Payment.delete_all
    [Electric, Building, Plumbing, Certinspection, Cofo, Miscreceipt].each do |model|
      next unless model.column_names.include?("Payment_Date")
      model.where.not(Payment_Date: nil).update_all(Payment_Date: nil)
    end
  end

  before { clear_receipts }

  it "totals this month against last month" do
    create(:electric, Permit: "E#{rand(10_000..99_999)}", Fee: 80, Payment_Date: Date.current.beginning_of_month)
    create(:building, Permit: "B#{rand(10_000..99_999)}", Fee: 20, Payment_Date: Date.current.prev_month.beginning_of_month)

    snap = described_class.snapshot(grain: "month", as_of: Date.current)
    expect(snap[:grain]).to eq("month")
    expect(snap[:current_total].to_f).to eq(80.0)
    expect(snap[:previous_total].to_f).to eq(20.0)
    first = snap[:bars].find { |bar| bar[:label] == "1" }
    expect(first[:current].to_f).to eq(80.0)
    expect(first[:previous].to_f).to eq(20.0)
  end

  it "compares two chosen months" do
    create(:electric, Permit: "E#{rand(10_000..99_999)}", Fee: 40, Payment_Date: Date.new(2026, 8, 10))
    create(:building, Permit: "B#{rand(10_000..99_999)}", Fee: 15, Payment_Date: Date.new(2026, 6, 10))

    snap = described_class.snapshot(grain: "month", as_of: "2026-08", compare_to: "2026-06")
    expect(snap[:current_label]).to eq("August 2026")
    expect(snap[:previous_label]).to eq("June 2026")
    expect(snap[:current_range_text]).to eq("Aug 1–31, 2026")
    expect(snap[:previous_range_text]).to eq("Jun 1–30, 2026")
    expect(snap[:current_start]).to eq(Date.new(2026, 8, 1))
    expect(snap[:current_total].to_f).to eq(40.0)
    expect(snap[:previous_total].to_f).to eq(15.0)
    day = snap[:bars].find { |bar| bar[:label] == "10" }
    expect(day[:current].to_f).to eq(40.0)
    expect(day[:previous].to_f).to eq(15.0)
  end

  it "parses a week number and lists week choices as Mon–Sun spans" do
    monday = Date.new(2026, 8, 24)
    snap = described_class.snapshot(grain: "week", as_of: "2026-W35", compare_to: "2026-W34")
    expect(snap[:current_start]).to eq(monday)
    expect(snap[:previous_start]).to eq(monday - 7)
    expect(snap[:current_label]).to include("Aug 24")
    expect(snap[:current_label]).to include("Aug 30")
    labels = described_class.period_choices("week", monday).map(&:first)
    expect(labels.first).to match(/Aug 24/)
  end

  it "accepts a typed past year and rejects a future year" do
    snap = described_class.snapshot(grain: "year", as_of: "2010", compare_to: "2009")
    expect(snap[:current_start]).to eq(Date.new(2010, 1, 1))
    expect(snap[:previous_start]).to eq(Date.new(2009, 1, 1))
    expect(snap[:current_label]).to eq("2010")

    capped = described_class.snapshot(grain: "year", as_of: "2099", compare_to: "2098")
    expect(capped[:current_start].year).to eq(Date.current.year)
    expect(capped[:current_start]).to be <= Date.current
  end

  it "aligns weekdays when comparing weeks" do
    this_monday = Date.current.beginning_of_week
    create(:electric, Permit: "E#{rand(10_000..99_999)}", Fee: 50, Payment_Date: this_monday)
    create(:building, Permit: "B#{rand(10_000..99_999)}", Fee: 25, Payment_Date: this_monday - 7)

    snap = described_class.snapshot(grain: "week", as_of: this_monday)
    expect(snap[:current_total].to_f).to eq(50.0)
    expect(snap[:previous_total].to_f).to eq(25.0)
    monday = snap[:bars].find { |bar| bar[:label] == "Mon" }
    expect(monday[:current].to_f).to eq(50.0)
    expect(monday[:previous].to_f).to eq(25.0)
  end
end
