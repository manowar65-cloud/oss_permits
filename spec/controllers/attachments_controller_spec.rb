require 'rails_helper'

RSpec.describe AttachmentsController, type: :controller do
  around(:each) do |example|
    DatabaseCleaner.strategy = :truncation
    DatabaseCleaner.cleaning do
      example.run
    end
  end

  let(:user) { create(:user, :admin, name: "Test User") }
  let(:contractor) { create(:contractor, LicenseNumber: '12345', LicenseClass: 'E') }
  let(:building) { create(:building) }

  before do
    # Skip authentication for controller tests
    allow(controller).to receive(:authenticate_user!).and_return(true)
    allow(controller).to receive(:user_signed_in?).and_return(true)
    allow(controller).to receive(:contractor_signed_in?).and_return(false)
    allow(controller).to receive(:current_contractor).and_return(nil)
    allow(controller).to receive(:current_user).and_return(user)
  end

  describe "GET #new" do
    it "renders the new template" do
      get :new
      expect(response).to render_template(:new)
    end

    it "assigns a new attachment" do
      get :new
      expect(assigns(:attachment)).to be_a_new(Attachment)
    end

    it "sets permit_type" do
      get :new
      expect(assigns(:permit_type)).to eq("Attachments")
    end

    context "with permit_type and permit_id params" do
      it "sets attachable_type and attachable_id" do
        get :new, params: { Permit_Type: "Building", permit_id: "123" }
        attachment = assigns(:attachment)
        expect(attachment.attachable_type).to eq("Building")
        expect(attachment.attachable_id).to eq(123) # Rails might convert to integer
      end
    end

    it "responds to XML format" do
      get :new, format: :xml
      expect(response.content_type).to include("application/xml")
    end
  end

  describe "POST #create" do
    let(:valid_params) do
      {
        attachment: {
          name: "Test Attachment",
          data_file_description: "Test description",
          attachable_type: "Building",
          attachable_id: building.id.to_s
        }
      }
    end

    let(:file_params) do
      temp_file = Tempfile.new(['test', '.txt'])
      temp_file.write("Test file content")
      temp_file.rewind

      valid_params.deep_merge(
        attachment: {
          data: fixture_file_upload(temp_file.path, 'text/plain')
        }
      )
    end

    context "with valid parameters" do
      it "creates a new attachment" do
        expect {
          post :create, params: file_params
        }.to change(Attachment, :count).by(1)
      end

      it "attaches the file" do
        post :create, params: file_params
        attachment = Attachment.last
        expect(attachment.data).to be_attached
      end

      it "sets file metadata" do
        post :create, params: file_params
        attachment = Attachment.last
        expect(attachment.content_type).to eq("text/plain")
        expect(attachment.data_file_size).to be > 0
      end

      it "redirects to the created attachment" do
        post :create, params: file_params
        expect(response).to redirect_to(Attachment.last)
      end

      it "sets success notice" do
        post :create, params: file_params
        expect(flash[:notice] || flash[:success]).to eq("Attachment uploaded successfully")
      end
    end

    context "without file upload" do
      it "does not create attachment" do
        expect {
          post :create, params: valid_params
        }.not_to change(Attachment, :count)
      end

      it "adds error to attachment" do
        post :create, params: { attachment: { name: "Test Attachment" } }
        expect(assigns(:attachment).errors[:data]).to include("Please select a file to upload using the file browser")
      end

      it "renders new template" do
        post :create, params: valid_params
        expect(response).to render_template(:new)
      end
    end

    context "with invalid file attachment" do
      let(:invalid_file_params) do
        {
          attachment: {
            name: "Test Attachment",
            data_file_description: "Test description",
            attachable_type: "Building",
            attachable_id: building.id.to_s,
            data: ""
          }
        }
      end

      it "does not create attachment with invalid file" do
        expect {
          post :create, params: invalid_file_params
        }.not_to change(Attachment, :count)
      end

      it "adds error to attachment with invalid file" do
        post :create, params: invalid_file_params
        expect(assigns(:attachment)).to be_a_new(Attachment)
      end
    end

  end

  describe "GET #show" do
    let(:attachment) { create(:attachment) }

    it "renders the show template" do
      get :show, params: { id: attachment.id }
      expect(response).to render_template(:show)
    end

    it "assigns the requested attachment" do
      get :show, params: { id: attachment.id }
      expect(assigns(:attachment)).to eq(attachment)
    end

    it "sets permit_type" do
      get :show, params: { id: attachment.id }
      expect(assigns(:permit_type)).to eq("Attachments")
    end

    it "responds to XML format" do
      get :show, params: { id: attachment.id }, format: :xml
      expect(response.content_type).to include("application/xml")
    end
  end

  describe "GET #edit" do
    let(:attachment) { create(:attachment) }

    it "renders the edit template" do
      get :edit, params: { id: attachment.id }
      expect(response).to render_template(:edit)
    end

    it "assigns the requested attachment" do
      get :edit, params: { id: attachment.id }
      expect(assigns(:attachment)).to eq(attachment)
    end

    it "sets permit_type" do
      get :edit, params: { id: attachment.id }
      expect(assigns(:permit_type)).to eq("Attachments")
    end
  end

  describe "PUT #update" do
    let(:attachment) { create(:attachment) }
    let(:update_params) do
      {
        id: attachment.id,
        attachment: {
          name: "Updated Attachment",
          data_file_description: "Updated description"
        }
      }
    end

    context "with valid parameters" do
      it "updates the attachment" do
        put :update, params: update_params
        attachment.reload
        expect(attachment.name).to eq("Updated Attachment")
        expect(attachment.data_file_description).to eq("Updated description")
      end

      it "sets updated_by" do
        put :update, params: update_params
        attachment.reload
        expect(attachment.updated_by).to eq(user.name)
      end

      it "redirects to the attachment" do
        put :update, params: update_params
        expect(response).to redirect_to(attachment)
      end

      it "sets success notice" do
        put :update, params: update_params
        expect(flash[:notice]).to eq("Attachment updated.")
      end
    end

    context "with file replacement" do
      let(:new_file_params) do
        temp_file = Tempfile.new(['new_test', '.pdf'])
        temp_file.write("New test content")
        temp_file.rewind

        update_params.deep_merge(
          attachment: {
            data: fixture_file_upload(temp_file.path, 'application/pdf')
          }
        )
      end

      it "replaces the file" do
        old_data_id = attachment.data.blob.id
        new_file_params = update_params.deep_merge(
          attachment: {
            data: fixture_file_upload(Rails.root.join('spec/fixtures/files/test.pdf'), 'application/pdf')
          }
        )
        put :update, params: new_file_params
        attachment.reload
        expect(attachment.data.blob.id).not_to eq(old_data_id)
      end

      it "updates file metadata" do
        put :update, params: new_file_params
        attachment.reload
        expect(attachment.content_type).to eq("application/pdf")
      end
    end

    context "with invalid parameters" do
      let(:invalid_params) do
        update_params.deep_merge(
          attachment: {
            name: ""  # Invalid: blank name
          }
        )
      end

      it "renders edit template" do
        put :update, params: invalid_params
        expect(response).to render_template(:edit)
      end

      it "returns unprocessable entity status" do
        put :update, params: invalid_params
        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    it "responds to XML format on success" do
      put :update, params: update_params, format: :xml
      expect(response.content_type).to include("application/xml")
    end

  end

  describe "DELETE #destroy" do
    let!(:attachment) { create(:attachment) }

    it "destroys the attachment" do
      expect {
        delete :destroy, params: { id: attachment.id }
      }.to change(Attachment, :count).by(-1)
    end

    it "redirects back with notice" do
      delete :destroy, params: { id: attachment.id }
      expect(response).to redirect_to(attachments_path)
      expect(flash[:notice]).to eq("Attachment destroyed.")
    end
  end

  describe "contractor authentication" do
    let(:contractor_permit) { create(:electric, License_Number: contractor.LicenseNumber, License_Class: contractor.LicenseClass, status: 0) }
    let(:contractor_attachment_params) do
      temp_file = Tempfile.new(['contractor_test', '.txt'])
      temp_file.write("Contractor test file")
      temp_file.rewind

      {
        attachment: {
          name: "Contractor Attachment",
          data_file_description: "Test attachment by contractor",
          attachable_type: "Electric",
          attachable_id: contractor_permit.id.to_s,
          data: fixture_file_upload(temp_file.path, 'text/plain')
        }
      }
    end

    before do
      allow(controller).to receive(:current_contractor).and_return(contractor)
      allow(controller).to receive(:contractor_signed_in?).and_return(true)
    end

    it "allows contractors to create attachments on their own permits" do
      expect {
        post :create, params: contractor_attachment_params
      }.to change(Attachment, :count).by(1)
    end
  end
end
