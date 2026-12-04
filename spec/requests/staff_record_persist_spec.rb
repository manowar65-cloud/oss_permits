require "rails_helper"

RSpec.describe "Staff persist documents, templates, and tickets", type: :request do
  include Warden::Test::Helpers
  include ActionDispatch::TestProcess::FixtureFile

  let!(:setting) { create(:appsetting) }
  let!(:permitnumber) { Permitnumber.find_by(id: 1) || create(:permitnumber, id: 1, ticketnumber: 17) }
  let(:parcel) do
    create(
      :assessor,
      OWNER_NAME_1: "Erin Sparks",
      OWNER_NAME_2: "Chris Sparks",
      MAILING_ADDRESS_1: "PO Box 12",
      MAILING_ADDRESS_2: "Attn Office",
      CITY: "Peabody",
      STATE_OR_COUNTRY: "MA",
      ZIP_CODE: "01960",
      STREET_NAME: "Oak St",
      STREET_NUMBER: "44"
    )
  end
  let(:doctype) { create(:doctype, Document: "Notice of Violation", Body: "Correct the listed work.") }
  let(:electric) { create(:electric, Parcel: parcel.ACCOUNT_NO, Street_Name: "Oak St", Street_Number: "44") }
  let(:building) { create(:building, Parcel: parcel.ACCOUNT_NO, Street_Name: "Oak St", Street_Number: "44") }
  let(:plumbing) do
    create(:plumbing, Parcel: parcel.ACCOUNT_NO, Street_Name: "Oak St", Street_Number: "44", Permit_Type: "Plumbing")
  end
  let(:clerk) { create(:user, :clerk, name: "Clerk Kim") }
  let(:inspector) { create(:user, :electric_inspector, name: "Electric Inspector") }
  let(:jpeg) { Rails.root.join("spec/fixtures/files/test.jpg") }

  after { Warden.test_reset! }

  def sign_in!(record, scope)
    logout(:contractor)
    logout(:user)
    login_as record, scope: scope
  end

  def document_payload(attrs = {})
    {
      document: {
        Parcel: parcel.ACCOUNT_NO,
        Street_Name: parcel.STREET_NAME,
        Street_Number: parcel.STREET_NUMBER,
        Owner: parcel.owner_line,
        Owner_Address: parcel.mailing_street,
        Owner_City: parcel.CITY,
        Owner_State: parcel.STATE_OR_COUNTRY,
        Owner_Zip: parcel.ZIP_CODE,
        Entry_Date: Date.current,
        DocType: doctype.Document,
        Inspector: inspector.name,
        Body: "Please close the open trench by Friday.",
        Description: "Open trench"
      }.merge(attrs)
    }
  end

  def pdf_plain_text(pdf)
    pdf.scan(/<([0-9A-Fa-f]+)>/).flatten.map { |hex| [hex].pack("H*") }.join
  end

  def ticket_payload(attrs = {})
    {
      Parcel: parcel.ACCOUNT_NO,
      ticket: {
        Parcel: parcel.ACCOUNT_NO,
        Permit: "#{permitnumber.year}#{format("%04d", permitnumber.ticketnumber)}",
        Street_Name: parcel.STREET_NAME,
        Street_Number: parcel.STREET_NUMBER,
        Caller: "Neighbor",
        Description: "Water in basement",
        Inspector: inspector.name,
        Entry_Date: Date.current,
        taken_by: inspector.name
      }.merge(attrs)
    }
  end

  shared_examples "can persist documents tickets and templates" do
    it "saves a document from an electric permit with Send To and inspector" do
      expect {
        post documents_path, params: document_payload(
          Permit: electric.Permit,
          Permit_Type: "Electric",
          Inspector: staff.name
        ).merge(ElectPermit: electric.Permit)
      }.to change(Document, :count).by(1)

      expect(response).to redirect_to(document_path(Document.last))
      doc = Document.last
      expect(doc.Owner).to eq("Erin Sparks Chris Sparks")
      expect(doc.Owner_Address).to eq("PO Box 12 Attn Office")
      expect(doc.Owner_City).to eq("Peabody")
      expect(doc.Permit).to eq(electric.Permit)
      expect(doc.Permit_Type).to eq("Electric")
      expect(doc.Inspector).to eq(staff.name)
      expect(doc.Body).to include("open trench")
    end

    it "saves a document from a plumbing permit" do
      expect {
        post documents_path, params: document_payload(
          Permit: plumbing.Permit,
          Permit_Type: "Plumbing",
          Inspector: staff.name
        ).merge(PlumbPermit: plumbing.Permit)
      }.to change(Document, :count).by(1)
      expect(Document.last.Permit).to eq(plumbing.Permit)
      expect(Document.last.Permit_Type).to eq("Plumbing")
    end

    it "saves a document from a building permit" do
      expect {
        post documents_path, params: document_payload(
          Permit: building.Permit,
          Permit_Type: "Building",
          Inspector: staff.name
        ).merge(BldPermit: building.Permit)
      }.to change(Document, :count).by(1)
      expect(Document.last.Permit).to eq(building.Permit)
    end

    it "saves a document from a parcel without a permit" do
      expect {
        post documents_path, params: document_payload(Inspector: staff.name).merge(Parcel: parcel.ACCOUNT_NO)
      }.to change(Document, :count).by(1)
      expect(Document.last.Parcel).to eq(parcel.ACCOUNT_NO)
      expect(Document.last.Owner).to eq("Erin Sparks Chris Sparks")
    end

    it "saves a ticket from a parcel and increments the ticket number once" do
      before = permitnumber.reload.ticketnumber
      expect {
        post tickets_path, params: ticket_payload(Inspector: staff.name)
      }.to change(Ticket, :count).by(1)
      expect(response).to redirect_to(ticket_path(Ticket.last))
      expect(permitnumber.reload.ticketnumber).to eq(before + 1)
      expect(Ticket.last.Parcel).to eq(parcel.ACCOUNT_NO)
      expect(Ticket.last.Permit).to eq("#{permitnumber.year}#{format("%04d", before)}")
    end

    it "refuses a new ticket form with no parcel" do
      get new_ticket_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("not authorized to directly go to this page")
      expect(response.body).not_to include("Call center request")
    end

    it "saves a document template" do
      expect {
        post doctypes_path, params: { doctype: { Document: "Stop Work #{staff.id}", Body: "Cease work until inspected." } }
      }.to change(Doctype, :count).by(1)
      expect(response).to redirect_to(doctypes_path)
      expect(Doctype.last.Body).to include("Cease work")
    end
  end

  context "clerk" do
    let(:staff) { clerk }
    before { sign_in! clerk, :user }
    include_examples "can persist documents tickets and templates"
  end

  context "electric inspector" do
    let(:staff) { inspector }
    before { sign_in! inspector, :user }
    include_examples "can persist documents tickets and templates"
  end

  it "does not let a contractor persist a document, ticket, or template" do
    contractor = create(:contractor, :online_access, LicenseClass: "A", LicenseType: "Electric")
    sign_in! contractor, :contractor

    expect {
      post documents_path, params: document_payload
    }.not_to change(Document, :count)

    expect {
      post tickets_path, params: ticket_payload
    }.not_to change(Ticket, :count)

    expect {
      post doctypes_path, params: { doctype: { Document: "Hijack", Body: "nope" } }
    }.not_to change(Doctype, :count)
  end

  describe "print" do
    let(:document) do
      create(
        :document,
        Parcel: parcel.ACCOUNT_NO,
        Owner: "Erin Sparks Chris Sparks",
        Owner_Address: "PO Box 12 Attn Office",
        Owner_City: "Peabody",
        Owner_State: "MA",
        Owner_Zip: "01960",
        Permit: electric.Permit,
        Permit_Type: "Electric",
        DocType: doctype.Document,
        Inspector: inspector.name,
        Body: "Please close the open trench by Friday.",
        Document_Location: nil
      )
    end

    before { sign_in! clerk, :user }

    it "prints a letter that includes Send To and the body without 500 when the file is missing" do
      FileUtils.rm_rf(Rails.root.join("public/docs/documents"))

      get print_document_documents_path, params: { id: document.id }
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("Couldn't create document")
      expect(response.body).to include("data:application/pdf;base64,")

      b64 = response.body[/data:application\/pdf;base64,([A-Za-z0-9+\/=]+)/, 1]
      text = pdf_plain_text(Base64.decode64(b64))
      expect(text).to include("Erin Sparks Chris Sparks")
      expect(text).to include("Please close the open trench by Friday.")
      expect(text).to include("Send To")
    end

    it "prints an envelope without 500" do
      get print_envelope_documents_path, params: { id: document.id }
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("data:application/pdf;base64,")

      b64 = response.body[/data:application\/pdf;base64,([A-Za-z0-9+\/=]+)/, 1]
      text = pdf_plain_text(Base64.decode64(b64))
      expect(text).to include("Erin Sparks Chris Sparks")
      expect(text).to include("PO Box 12 Attn Office")
    end
  end

  describe "attachments" do
    it "accepts a JPEG on a permit" do
      sign_in! clerk, :user
      expect {
        post attachments_path, params: {
          attachment: {
            name: "Site photo",
            data_file_description: "front",
            attachable_type: "Electric",
            attachable_id: electric.id,
            data: fixture_file_upload(jpeg, "image/jpeg")
          }
        }
      }.to change(Attachment, :count).by(1)
      expect(Attachment.last.content_type).to eq("image/jpeg")
    end

    it "does not let a contractor attach to another contractor's permit" do
      owner = create(:contractor, :online_access, LicenseNumber: electric.License_Number.to_s, LicenseClass: electric.License_Class, LicenseType: "Electric")
      other = create(:contractor, :online_access, LicenseNumber: rand(400_000..409_999).to_s, LicenseClass: "A", LicenseType: "Electric")
      sign_in! other, :contractor

      expect {
        post attachments_path, params: {
          attachment: {
            name: "steal",
            attachable_type: "Electric",
            attachable_id: electric.id,
            data: fixture_file_upload(jpeg, "image/jpeg")
          }
        }
      }.not_to change(Attachment, :count)
      expect(owner).to be_present
    end
  end
end
