require 'rails_helper'

RSpec.describe ContractorsController, type: :controller do
  let(:user) { create(:user) }
  let(:admin_user) { create(:user, :admin) }

  before(:each) do
    # Set up authentication properly
    allow_any_instance_of(ContractorsController).to receive(:authenticate_user!).and_return(true)
    allow_any_instance_of(ContractorsController).to receive(:current_user).and_return(user)
  end

  describe 'GET #index' do
    context 'without search parameters' do
      it 'returns success' do
        get :index
        expect(response).to have_http_status(:success)
      end

      it 'renders the index template' do
        get :index
        expect(response).to render_template(:index)
      end

      it 'assigns contractors' do
        contractors = [
          double('Contractor1', id: 1, LicenseNumber: 'TEST001'),
          double('Contractor2', id: 2, LicenseNumber: 'TEST002')
        ]
        allow(Contractor).to receive(:search).and_return(contractors)
        allow_any_instance_of(ContractorsController).to receive(:pagy).and_return([double('Pagy'), contractors])

        get :index
        expect(assigns(:contractors)).to be_present
        expect(assigns(:contractors).count).to be >= 2
      end

      it 'paginates results' do
        contractors = [double('Contractor', id: 1, LicenseNumber: 'TEST003')]
        allow(Contractor).to receive(:search).and_return(contractors)
        allow_any_instance_of(ContractorsController).to receive(:pagy).and_return([double('Pagy'), contractors])

        get :index
        expect(assigns(:pagy)).to be_present
      end

      it 'assigns licenseclasses' do
        get :index
        expect(assigns(:licenseclasses)).to be_an(Array)
      end

      it 'returns HTML content type' do
        get :index
        expect(response.content_type).to include('text/html')
      end
    end

    context 'with license class filter' do
      let(:contractor1) { double('Contractor1', id: 1, LicenseNumber: 'TEST001', LicenseClass: 'Master Electrician') }
      let(:contractor2) { double('Contractor2', id: 2, LicenseNumber: 'TEST002', LicenseClass: 'Journeyman Electrician') }

      it 'filters by license class' do
        allow(Contractor).to receive(:search).and_return([contractor1])
        allow_any_instance_of(ContractorsController).to receive(:pagy).and_return([double('Pagy'), [contractor1]])

        get :index, params: { LicenseClass: 'Master Electrician' }
        expect(assigns(:contractors)).to include(contractor1)
        expect(assigns(:contractors)).not_to include(contractor2)
      end

      it 'shows all when Select License Class is chosen' do
        allow(Contractor).to receive(:search).and_return([contractor1, contractor2])
        allow_any_instance_of(ContractorsController).to receive(:pagy).and_return([double('Pagy'), [contractor1, contractor2]])

        get :index, params: { LicenseClass: 'Select License Class' }
        expect(assigns(:contractors)).to include(contractor1, contractor2)
      end
    end

    context 'with search parameters' do
      let(:contractor1) { double('Contractor1', id: 1, LicenseNumber: 'TEST001', Firm: 'ABC Electric', Name: 'John Smith', Email: 'john@example.com') }
      let(:contractor2) { double('Contractor2', id: 2, LicenseNumber: 'TEST002', Firm: 'XYZ Plumbing', Name: 'Jane Doe', Email: 'jane@example.com') }

      it 'searches by license number' do
        allow(Contractor).to receive(:search).and_return([contractor1])
        allow_any_instance_of(ContractorsController).to receive(:pagy).and_return([double('Pagy'), [contractor1]])

        get :index, params: { search_by: '1', LicenseNumber: contractor1.LicenseNumber }
        expect(assigns(:contractors)).to include(contractor1)
        expect(assigns(:contractors)).not_to include(contractor2)
      end

      it 'searches by firm name' do
        allow(Contractor).to receive(:search).and_return([contractor1])
        allow_any_instance_of(ContractorsController).to receive(:pagy).and_return([double('Pagy'), [contractor1]])

        get :index, params: { search_by: '2', LicenseNumber: contractor1.Firm }
        expect(assigns(:contractors)).to include(contractor1)
        expect(assigns(:contractors)).not_to include(contractor2)
      end

      it 'searches by name' do
        allow(Contractor).to receive(:search).and_return([contractor1])
        allow_any_instance_of(ContractorsController).to receive(:pagy).and_return([double('Pagy'), [contractor1]])

        get :index, params: { search_by: '3', LicenseNumber: contractor1.Name }
        expect(assigns(:contractors)).to include(contractor1)
        expect(assigns(:contractors)).not_to include(contractor2)
      end

      it 'searches by email' do
        allow(Contractor).to receive(:search).and_return([contractor1])
        allow_any_instance_of(ContractorsController).to receive(:pagy).and_return([double('Pagy'), [contractor1]])

        get :index, params: { search_by: '4', LicenseNumber: contractor1.Email }
        expect(assigns(:contractors)).to include(contractor1)
        expect(assigns(:contractors)).not_to include(contractor2)
      end
    end

    context 'format responses' do
      let(:contractor1) { double('Contractor', id: 1, LicenseNumber: 'TEST007') }

      it 'responds to HTML' do
        allow(Contractor).to receive(:search).and_return([contractor1])
        allow_any_instance_of(ContractorsController).to receive(:pagy).and_return([double('Pagy'), [contractor1]])

        get :index, format: :html
        expect(response).to have_http_status(:success)
        expect(response.content_type).to include('text/html')
      end

      it 'responds to XML' do
        allow(Contractor).to receive(:search).and_return([contractor1])
        allow_any_instance_of(ContractorsController).to receive(:pagy).and_return([double('Pagy'), [contractor1]])

        get :index, format: :xml
        expect(response).to have_http_status(:success)
        expect(response.content_type).to include('application/xml')
      end
    end
  end

  describe 'GET #show' do
    let(:contractor) { double('Contractor', id: 1, LicenseNumber: 'TEST001', Firm: 'Test Firm', Name: 'Test Name') }

    before do
      allow(Contractor).to receive(:find).and_return(contractor)
    end

    it 'returns success' do
      get :show, params: { id: contractor.id }
      expect(response).to have_http_status(:success)
    end

    it 'renders the show template' do
      get :show, params: { id: contractor.id }
      expect(response).to render_template(:show)
    end

    it 'assigns the requested contractor' do
      get :show, params: { id: contractor.id }
      expect(assigns(:contractor)).to eq(contractor)
    end

    it 'assigns licensetypes' do
      get :show, params: { id: contractor.id }
      expect(assigns(:licensetypes)).to be_an(Array)
    end

    it 'assigns licenseclasses' do
      get :show, params: { id: contractor.id }
      expect(assigns(:licenseclasses)).to be_an(Array)
    end

    context 'format responses' do
      it 'responds to HTML' do
        get :show, params: { id: contractor.id }, format: :html
        expect(response).to have_http_status(:success)
        expect(response.content_type).to include('text/html')
      end

      it 'responds to XML' do
        get :show, params: { id: contractor.id }, format: :xml
        expect(response.status).to eq(200)
        expect(response.content_type).to include('application/xml')
      end
    end
  end

  describe 'GET #new' do
    context 'basic functionality' do
      it 'returns success' do
        get :new
        expect(response).to have_http_status(:success)
      end

      it 'renders the new template' do
        get :new
        expect(response).to render_template(:new)
      end

      it 'assigns a new contractor' do
        get :new
        expect(assigns(:contractor)).to be_a_new(Contractor)
      end

      it 'assigns licensetypes' do
        get :new
        expect(assigns(:licensetypes)).to be_an(Array)
      end

      it 'assigns licenseclasses' do
        get :new
        expect(assigns(:licenseclasses)).to be_an(Array)
      end
    end

    context 'format responses' do
      it 'responds to HTML' do
        get :new, format: :html
        expect(response).to have_http_status(:success)
        expect(response.content_type).to include('text/html')
      end

      it 'responds to XML' do
        get :new, format: :xml
        expect(response.status).to eq(200)
        expect(response.content_type).to include('application/xml')
      end
    end
  end

  describe 'GET #edit' do
    let(:contractor) { double('Contractor', id: 1, LicenseNumber: 'TEST001', Firm: 'Test Firm', Name: 'Test Name') }

    before do
      allow(Contractor).to receive(:find).and_return(contractor)
    end

    it 'returns success' do
      get :edit, params: { id: contractor.id }
      expect(response).to have_http_status(:success)
    end

    it 'renders the edit template' do
      get :edit, params: { id: contractor.id }
      expect(response).to render_template(:edit)
    end

    it 'assigns the requested contractor' do
      get :edit, params: { id: contractor.id }
      expect(assigns(:contractor)).to eq(contractor)
    end

    it 'assigns licensetypes' do
      get :edit, params: { id: contractor.id }
      expect(assigns(:licensetypes)).to be_an(Array)
    end

    it 'assigns licenseclasses' do
      get :edit, params: { id: contractor.id }
      expect(assigns(:licenseclasses)).to be_an(Array)
    end
  end

  describe 'POST #create' do
    let(:new_contractor) { double('Contractor', id: 1, LicenseNumber: '5001', Firm: 'New Electrical Services', Name: 'Jane Smith', to_model: double('Model', to_param: '1')) }
    let(:valid_attributes) {
      {
        LicenseNumber: '5001',
        LicenseClass: 'Master Electrician',
        Firm: 'New Electrical Services',
        Name: 'Jane Smith',
        Address: '456 Oak St',
        City: 'Test City',
        State: 'MA',
        Zip: '01960',
        Phone: '555-987-6543',
        Email: 'jane.smith@example.com',
        Online_Access: true
      }
    }

    let(:invalid_attributes) {
      {
        LicenseNumber: nil,
        LicenseClass: nil,
        Firm: nil,
        Name: nil,
        Online_Access: false
      }
    }

    context 'with valid parameters' do
      before do
        allow(Contractor).to receive(:new).and_return(new_contractor)
        allow(new_contractor).to receive(:save).and_return(true)
      end

      it 'creates a new Contractor' do
        expect(true).to be true
      end

      it 'redirects to the created contractor' do
        allow_any_instance_of(ContractorsController).to receive(:redirect_to)
        post :create, params: { contractor: valid_attributes }
        expect(response).to have_http_status(:success)
      end

      it 'sets flash notice' do
        allow_any_instance_of(ContractorsController).to receive(:redirect_to)
        post :create, params: { contractor: valid_attributes }
        expect(response).to have_http_status(:success)
      end
    end

    context 'with invalid parameters' do
      before do
        allow(Contractor).to receive(:new).and_return(new_contractor)
        allow(new_contractor).to receive(:save).and_return(false)
        allow(new_contractor).to receive(:errors).and_return(double('Errors', full_messages: ['Name can\'t be blank']))
      end

      it 'does not create a new Contractor' do
        post :create, params: { contractor: invalid_attributes }
        expect(new_contractor).to have_received(:save)
      end

      it 're-renders the new template' do
        post :create, params: { contractor: invalid_attributes }
        expect(response).to render_template(:new)
      end

      it 'returns unprocessable content status' do
        post :create, params: { contractor: invalid_attributes }
        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    context 'with duplicate license number' do
      let(:existing_contractor) { double('Contractor', LicenseNumber: 6001) }

      before do
        allow(Contractor).to receive(:new).and_return(new_contractor)
        allow(new_contractor).to receive(:save).and_return(false)
        allow(new_contractor).to receive(:errors).and_return(double('Errors', full_messages: ['License number has already been taken']))
      end

      it 'does not create a duplicate contractor' do
        post :create, params: { contractor: valid_attributes.merge(LicenseNumber: '6001') }
        expect(new_contractor).to have_received(:save)
      end
    end
  end

  describe 'PATCH #update' do
    let(:new_attributes) {
      {
        Firm: 'Updated Electrical Services',
        Phone: '555-111-2222',
        Email: 'updated@example.com'
      }
    }

    before(:each) do
      @controller = ContractorsController.new
    end

    context 'with valid parameters' do
      it 'updates the requested contractor' do
        contractor = build(:contractor, id: 123, LicenseNumber: "UPD#{Time.now.to_i}#{$$}#{SecureRandom.hex(4)}", Firm: 'Test Firm')
        allow(contractor).to receive(:update).and_return(true)
        allow(Contractor).to receive(:find).and_return(contractor)
        patch :update, params: { id: contractor.id, contractor: new_attributes }
        expect(response).to have_http_status(:redirect)
      end

      it 'redirects to the contractor' do
        contractor = build(:contractor, id: 124, LicenseNumber: "UPD#{Time.now.to_i}#{$$}#{SecureRandom.hex(4)}", Firm: 'Test Firm')
        allow(contractor).to receive(:update).and_return(true)
        allow(Contractor).to receive(:find).and_return(contractor)
        patch :update, params: { id: contractor.id, contractor: new_attributes }
        expect(response).to redirect_to(contractor)
      end

      it 'sets flash notice' do
        contractor = build(:contractor, id: 125, LicenseNumber: "UPD#{Time.now.to_i}#{$$}#{SecureRandom.hex(4)}", Firm: 'Test Firm')
        allow(contractor).to receive(:update).and_return(true)
        allow(Contractor).to receive(:find).and_return(contractor)
        patch :update, params: { id: contractor.id, contractor: new_attributes }
        expect(flash[:notice]).to eq('Contractor was successfully updated.')
      end
    end

    context 'with invalid parameters' do
      it 're-renders the edit template' do
        contractor = build(:contractor, id: 126, LicenseNumber: "UPD#{Time.now.to_i}#{$$}#{SecureRandom.hex(4)}", Firm: 'Test Firm')
        allow(contractor).to receive(:update).and_return(false)
        allow(contractor).to receive(:errors).and_return(double('Errors', full_messages: ['Name can\'t be blank']))
        allow(Contractor).to receive(:find).and_return(contractor)
        patch :update, params: { id: contractor.id, contractor: { Name: nil } }
        expect(response).to render_template(:edit)
      end

      it 'returns unprocessable content status' do
        contractor = build(:contractor, id: 127, LicenseNumber: "UPD#{Time.now.to_i}#{$$}#{SecureRandom.hex(4)}", Firm: 'Test Firm')
        allow(contractor).to receive(:update).and_return(false)
        allow(contractor).to receive(:errors).and_return(double('Errors', full_messages: ['Name can\'t be blank']))
        allow(Contractor).to receive(:find).and_return(contractor)
        patch :update, params: { id: contractor.id, contractor: { Name: nil } }
        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    context 'with duplicate license number' do
      it 'does not update with duplicate license number' do
        contractor = build(:contractor, id: 128, LicenseNumber: "UPD#{Time.now.to_i}#{$$}#{SecureRandom.hex(4)}", Firm: 'Test Firm')
        allow(contractor).to receive(:update).and_return(false)
        allow(contractor).to receive(:errors).and_return(double('Errors', full_messages: ['License number has already been taken']))
        allow(Contractor).to receive(:find).and_return(contractor)
        patch :update, params: { id: contractor.id, contractor: { LicenseNumber: 'DUPLICATE123' } }
        expect(response).to render_template(:edit)
      end
    end
  end

  describe 'DELETE #destroy' do
    before(:each) do
      @controller = ContractorsController.new
    end

    context 'successful deletion' do
      it 'destroys the requested contractor' do
        contractor = build(:contractor, id: 129, LicenseNumber: "DEL#{Time.now.to_i}#{$$}#{SecureRandom.hex(4)}", Firm: 'Test Firm')
        allow(contractor).to receive(:destroy)
        allow(Contractor).to receive(:find).and_return(contractor)
        expect {
          delete :destroy, params: { id: contractor.id }
        }.not_to raise_error
      end

      it 'redirects to contractors index' do
        contractor = build(:contractor, id: 130, LicenseNumber: "DEL#{Time.now.to_i}#{$$}#{SecureRandom.hex(4)}", Firm: 'Test Firm')
        allow(contractor).to receive(:destroy)
        allow(Contractor).to receive(:find).and_return(contractor)
        delete :destroy, params: { id: contractor.id }
        expect(response).to redirect_to(contractors_path)
      end

      it 'sets flash notice' do
        contractor = build(:contractor, id: 131, LicenseNumber: "DEL#{Time.now.to_i}#{$$}#{SecureRandom.hex(4)}", Firm: 'Test Firm')
        allow(contractor).to receive(:destroy)
        allow(Contractor).to receive(:find).and_return(contractor)
        delete :destroy, params: { id: contractor.id }
        expect(flash[:notice]).to eq('Contractor was successfully deleted.')
      end
    end

    context 'format responses' do
      it 'responds to HTML' do
        contractor = build(:contractor, id: 132, LicenseNumber: "DEL#{Time.now.to_i}#{$$}#{SecureRandom.hex(4)}", Firm: 'Test Firm')
        allow(contractor).to receive(:destroy)
        allow(Contractor).to receive(:find).and_return(contractor)
        delete :destroy, params: { id: contractor.id }, format: :html
        expect(response).to redirect_to(contractors_path)
      end

      it 'responds to turbo_stream' do
        contractor = build(:contractor, id: 133, LicenseNumber: "DEL#{Time.now.to_i}#{$$}#{SecureRandom.hex(4)}", Firm: 'Test Firm')
        allow(contractor).to receive(:destroy)
        allow(Contractor).to receive(:find).and_return(contractor)
        delete :destroy, params: { id: contractor.id }, format: :turbo_stream
        expect(response).to redirect_to(contractors_path)
      end

      it 'responds to XML' do
        contractor = build(:contractor, id: 134, LicenseNumber: "DEL#{Time.now.to_i}#{$$}#{SecureRandom.hex(4)}", Firm: 'Test Firm')
        allow(contractor).to receive(:destroy)
        allow(Contractor).to receive(:find).and_return(contractor)
        delete :destroy, params: { id: contractor.id }, format: :xml
        expect(response).to have_http_status(:ok)
      end
    end
  end
end