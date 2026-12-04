require "rails_helper"

RSpec.describe "Attachment uploads", type: :request do
  include ActionDispatch::TestProcess::FixtureFile

  let(:user) { create(:user, :admin) }
  let(:building) { create(:building) }
  let(:pdf_path) { Rails.root.join("spec/fixtures/files/test.pdf") }

  before { login_as(user, scope: :user) }

  def upload(file, content_type, extra = {})
    post attachments_path, params: {
      attachment: {
        name: "Upload test",
        data_file_description: "spec",
        attachable_type: "Building",
        attachable_id: building.id,
        data: fixture_file_upload(file, content_type)
      }.merge(extra)
    }
  end

  it "accepts a real PDF" do
    expect { upload(pdf_path, "application/pdf") }.to change(Attachment, :count).by(1)
    expect(response).to redirect_to(attachment_path(Attachment.last))
    expect(Attachment.last.data).to be_attached
    expect(Attachment.last.content_type).to eq("application/pdf")
  end

  it "rejects a PDF content-type whose bytes are not a PDF" do
    spoof = Rails.root.join("tmp/spoofed.pdf")
    File.write(spoof, "this is not a pdf")
    expect { upload(spoof, "application/pdf") }.not_to change(Attachment, :count)
    expect(response).to have_http_status(:unprocessable_content)
  ensure
    FileUtils.rm_f(spoof) if defined?(spoof)
  end

  it "rejects a disallowed content type" do
    exe = Rails.root.join("tmp/payload.exe")
    File.binwrite(exe, "MZ")
    expect { upload(exe, "application/x-msdownload") }.not_to change(Attachment, :count)
    expect(response).to have_http_status(:unprocessable_content)
  ensure
    FileUtils.rm_f(exe) if defined?(exe)
  end

  it "rejects a file larger than the limit" do
    stub_const("AttachmentsController::MAX_FILE_SIZE", 20)
    expect { upload(pdf_path, "application/pdf") }.not_to change(Attachment, :count)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "rejects an attachable type that is not allowlisted" do
    expect {
      upload(pdf_path, "application/pdf", attachable_type: "User", attachable_id: user.id)
    }.not_to change(Attachment, :count)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "requires a signed-in user" do
    logout
    upload(pdf_path, "application/pdf")
    expect(response).to redirect_to(new_contractor_session_path)
  end
end
