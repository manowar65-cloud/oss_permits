require "rails_helper"

RSpec.describe SearchPdf do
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

  it "renders a PDF with a title and table rows" do
    create(:appsetting, CityName: "Peabody") unless Appsetting.exists?
    data = described_class.render(
      title: "Electric Permits",
      headers: %w[Permit Parcel],
      rows: [["E1", "P1"]]
    )

    expect(data[0, 4]).to eq("%PDF")
    expect(data.bytesize).to be > 100
    text = pdf_text(data)
    expect(text).to include("Electric Permits")
    expect(text).to include("Inspectional Services")
    expect(text).to include("E1")
  end
end
