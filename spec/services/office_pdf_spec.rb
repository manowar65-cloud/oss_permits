require "rails_helper"

RSpec.describe OfficePdf do
  def pdf_text(data)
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

  before { create(:appsetting, CityName: "Peabody") unless Appsetting.exists? }

  it "renders a receipt with city letterhead and the fee" do
    ci = build(:certinspection, Permit: "260100", Fee: 100, Owner: "Pat Owner", Street_Name: "Main St", Street_Number: 10)
    data = described_class.record_receipt(title: "Certificate of Inspection Receipt", record: ci)
    expect(data[0, 4]).to eq("%PDF")
    text = pdf_text(data)
    expect(text).to include("Certificate of Inspection Receipt")
    expect(text).to include("Inspectional Services")
    expect(text).to include("260100")
    expect(text).to include("Pat Owner")
    expect(text).to include("100")
    expect(text).to include("Payer copy")
  end

  it "renders a payment receipt" do
    permit = create(:electric, Permit: "E#{rand(10_000)}", Fee: 50)
    payment = create(:payment, paymentable: permit, amount: 50, payment_method: :cash, status: :completed)
    data = described_class.payment_receipt(payment)
    text = pdf_text(data)
    expect(text).to include("Payment Receipt")
    expect(text).to include(payment.payment_number)
    expect(text).to include("50")
  end
end
