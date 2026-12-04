require "rails_helper"

RSpec.describe "Search Screen / PDF / CSV exports", type: :request do
  include Warden::Test::Helpers

  let(:admin) { create(:user, :admin) }

  after { Warden.test_reset! }

  before { login_as admin, scope: :user }

  it "opens permit search PDF in the same window with a back button" do
    create(:electric, Permit: "PDF#{rand(10_000)}", Parcel: "LOT-PDF", Description: "Export me")

    get permits_path(Permit_Type: "Electric", view: "PDF")

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to include("html")
    expect(response.body).to include("Back to last page")
    expect(response.body).to include("js-back-or-href")
    expect(response.body).to include("receipt-frame")
    expect(response.body).to include("view=PDF")
    expect(response.body).to include(".pdf")
  end

  it "serves the raw permit PDF for the iframe" do
    create(:electric, Permit: "PDF#{rand(10_000)}")

    get permits_path(Permit_Type: "Electric", view: "PDF", format: :pdf)

    expect(response).to have_http_status(:ok)
    expect(response.body[0, 4]).to eq("%PDF")
  end

  it "still exports permit search as CSV" do
    create(:electric, Permit: "CSV#{rand(10_000)}")

    get permits_path(Permit_Type: "Electric", view: "CSV")

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to include("csv")
  end

  it "exports document search as a PDF" do
    create(:document)

    get documents_path(view: "PDF")

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Back to last page")
    expect(response.body).to include("js-back-or-href")
  end

  it "opens certificate inspection search PDF with a back button" do
    create(:certinspection, Permit: "CI#{rand(10_000)}")

    get certinspections_path(view: "PDF")

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Back to last page")
    expect(response.body).to include("js-back-or-href")
  end

  it "exports building and plumbing search as CSV" do
    create(:building, Permit: "BCSV#{rand(100..999)}")
    create(:plumbing, Permit: "PCSV#{rand(100..999)}")

    get permits_path(Permit_Type: "Building", view: "CSV")
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to include("csv")

    get permits_path(Permit_Type: "Plumbing", view: "CSV")
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to include("csv")
  end

  it "exports tickets and CO search as CSV" do
    create(:ticket)
    create(:cofo)

    get tickets_path(format: :csv)
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to include("csv")

    get cofos_path(format: :csv)
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to include("csv")
  end

  it "returns an empty Screen search without 500" do
    get permits_path(Permit_Type: "Electric", search_by: "Permit", search: "ZZZNOMATCH999")
    expect(response).to have_http_status(:ok)
  end

  it "searches a name with an apostrophe and does not 500 on special characters" do
    create(:electric, Permit: "OBR#{rand(100..999)}", Owner: "O'Brien %test", Description: "apostrophe lot")

    get permits_path(Permit_Type: "Electric", search_by: "Owner", search: "O'Brien")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("O&#39;Brien").or include("O'Brien")

    get permits_path(Permit_Type: "Electric", search_by: "Permit", search: "%")
    expect(response).to have_http_status(:ok)
  end

  it "filters the electric index to submitted when following View all submitted" do
    create(:electric, Permit: "APP5551", status: 1, Description: "Keep submitted")
    create(:electric, Permit: "APP5550", status: 0, Description: "Hide draft")

    get permits_path(Permit_Type: "Electric", status: "submitted")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("APP5551")
    expect(response.body).not_to include("APP5550")
  end

  it "does not force the search form PDF action onto a raw .pdf URL" do
    js = Rails.root.join("app/assets/javascripts/search_form.js").read
    expect(js).not_to match(/value === 'PDF'[\s\S]*form\.action = newAction \+ '\.pdf'/)
  end
end
