require "rails_helper"

RSpec.describe PdfFormFiller do
  let(:template) { Rails.root.join("public", "Receipt_1.pdf") }

  it "opens a template and writes a PDF without Java" do
    skip "template missing" unless template.exist?

    out = Rails.root.join("tmp", "pdf_form_filler_spec.pdf")
    FileUtils.mkdir_p(out.dirname)
    described_class.fill(template, "ReceiptType" => "Test Receipt").write(out)

    expect(File.exist?(out)).to be true
    expect(File.binread(out)[0, 4]).to eq("%PDF")
  ensure
    File.delete(out) if out && File.exist?(out)
  end

  it "does not raise when a field name is missing" do
    skip "template missing" unless template.exist?

    expect {
      described_class.fill(template, "NotARealField" => "x")
    }.not_to raise_error
  end
end
