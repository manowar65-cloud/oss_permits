require "rails_helper"

RSpec.describe "Document downloads", type: :request do
  let(:user) { create(:user, :admin) }
  let(:docs_dir) { Rails.root.join("uploads", "documents") }

  before do
    FileUtils.mkdir_p(docs_dir)
    login_as(user, scope: :user)
  end

  it "serves a file that lives under uploads/documents" do
    path = docs_dir.join("ok-#{SecureRandom.hex(4)}.txt")
    File.write(path, "safe document")
    document = create(:document, Document_Location: path.basename.to_s)

    get view_doc_documents_path, params: { id: document.id }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("safe document")
  ensure
    FileUtils.rm_f(path) if defined?(path)
  end

  it "does not follow a path outside uploads/documents" do
    document = create(:document, Document_Location: "../../Gemfile")
    get view_doc_documents_path, params: { id: document.id }
    expect(response).to have_http_status(:not_found)
    expect(response.body).not_to include("source 'https://rubygems.org'")
  end
end
