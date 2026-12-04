require "rails_helper"

RSpec.describe ReceiptReport do
  def clear_receipts
    Payment.delete_all
    [Electric, Building, Plumbing, Certinspection, Cofo, Miscreceipt].each do |model|
      next unless model.column_names.include?("Payment_Date")
      model.where.not(Payment_Date: nil).update_all(Payment_Date: nil)
    end
  end

  before { clear_receipts }

  it "includes a Payment row and a legacy Payment_Date without doubling the Payment record" do
    electric = create(:electric, Permit: "E#{rand(10_000..99_999)}", Fee: 40, Payment_Date: Date.new(2026, 8, 15))
    payment = create(
      :payment,
      :completed,
      :cash,
      paymentable: electric,
      amount: 40,
      processed_at: Time.zone.parse("2026-08-15 11:00"),
      user: create(:user)
    )
    other = create(:building, Permit: "B#{rand(10_000..99_999)}", Fee: 90, Payment_Date: Date.new(2026, 8, 15))

    rows = described_class.rows(from: Date.new(2026, 8, 15), to: Date.new(2026, 8, 15))
    numbers = rows.map { |row| row.number.to_s }
    expect(numbers).to include(electric.Permit)
    expect(numbers).to include(other.Permit)
    expect(rows.count { |row| row.number.to_s == electric.Permit }).to eq(1)
    expect(rows.find { |row| row.number.to_s == electric.Permit }.amount.to_f).to eq(payment.amount.to_f)
    expect(described_class.total(rows).to_f).to eq(130.0)
  end

  it "breaks CSV totals down by month" do
    create(:electric, Permit: "E#{rand(10_000..99_999)}", Fee: 40, Payment_Date: Date.new(2026, 1, 10))
    create(:building, Permit: "B#{rand(10_000..99_999)}", Fee: 90, Payment_Date: Date.new(2026, 2, 5))

    csv = described_class.csv(from: Date.new(2026, 1, 1), to: Date.new(2026, 2, 28))
    expect(csv).to include("Totals by month")
    expect(csv).to include("January 2026")
    expect(csv).to include("February 2026")
    expect(csv).to include("Grand total")
    expect(csv).to include("$40.00")
    expect(csv).to include("$90.00")
    expect(csv).to include("$130.00")
    expect(csv).not_to include("January 2026 total")
    summary, detail = csv.split("Date,Type,Number")
    expect(summary).to include("Grand total")
    expect(detail).not_to include("Grand total")
  end
end
