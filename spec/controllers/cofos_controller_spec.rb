# spec/controllers/cofos_controller_spec.rb
require 'rails_helper'

RSpec.describe CofosController, type: :controller do
  let(:user) { create(:user) }
  let(:building) { create(:building) }
  let(:cofo) { create(:cofo, Permit: building.Permit) }
  let(:permitnumber) { create(:permitnumber) }
  let(:appsetting) { create(:appsetting) }

  before do
    allow(controller).to receive(:authenticate_user!).and_return(true)
    allow(controller).to receive(:current_user).and_return(user)
    appsetting # Ensure appsetting exists
    permitnumber # Ensure permitnumber exists

    # Ensure permitnumber with id=1 exists for controller
    Permitnumber.find_or_create_by(id: 1) do |pn|
      pn.conumber = 7000
      pn.year = Date.today.year.to_s
    end

    # Create some Cotype records for testing
    Cotype.create!(CoType: 'Temp CO') unless Cotype.exists?(CoType: 'Temp CO')
    Cotype.create!(CoType: 'Final CO') unless Cotype.exists?(CoType: 'Final CO')
  end

  describe 'GET #index' do
    let!(:cofo1) { create(:cofo, Permit: building.Permit) }
    let!(:cofo2) { create(:cofo, Permit: building.Permit) }

    before do
      allow(controller).to receive(:authenticate_user!).and_return(true)
      allow(controller).to receive(:current_user).and_return(user)
    end

    context 'without search parameters' do
    it 'returns all cofos' do
      get :index
      expect(assigns(:cofos)).to be_a(ActiveRecord::Relation)
    end

      it 'paginates results' do
        get :index
        expect(assigns(:pagy)).to be_present
      end
    end

    context 'with Map_Lot parameter' do
      it 'filters by parcel' do
        get :index, params: { Map_Lot: cofo1.Parcel }
        expect(assigns(:cofos)).to be_a(ActiveRecord::Relation)
      end
    end

    context 'with search parameters' do
      it 'searches by permit' do
        get :index, params: { search: cofo1.Permit, search_by: 'Permit' }
        expect(assigns(:cofos)).to include(cofo1)
      end

      it 'searches with date range' do
        get :index, params: {
          search: cofo1.Permit,
          search_by: 'Permit',
          from: 1.month.ago.to_date.to_s,
          to: 1.month.from_now.to_date.to_s
        }
        expect(assigns(:cofos)).to include(cofo1)
      end
    end

    context 'format responses' do
      it 'responds to HTML' do
        get :index, format: :html
        expect(response).to have_http_status(:success)
      end

      it 'responds to XML' do
        get :index, format: :xml
        expect(response).to have_http_status(:success)
        expect(response.content_type).to include('application/xml')
      end

      it 'responds to PDF' do
        get :index, format: :pdf
        expect(response).to have_http_status(:success)
        expect(response.content_type).to include('application/pdf')
      end

      it 'responds to CSV' do
        get :index, format: :csv
        expect(response).to have_http_status(:success)
        expect(response.content_type).to include('text/csv')
      end
    end
  end

  describe 'GET #show' do
    it 'assigns the requested cofo' do
      get :show, params: { id: cofo.id }
      expect(assigns(:cofo)).to eq(cofo)
    end

    it 'assigns cotypes' do
      get :show, params: { id: cofo.id }
      expect(assigns(:cotypes)).to be_present
    end

    it 'assigns building permit' do
      get :show, params: { id: cofo.id }
      expect(assigns(:building_permit)).to eq(building)
    end

    it 'returns success' do
      get :show, params: { id: cofo.id }
      expect(response).to have_http_status(:success)
    end
  end

  describe 'GET #new' do
    let(:electric_permit) { create(:electric, Building_Permit_Number: building.Permit, Temp_Co: true, Final_Co: true) }
    let(:plumbing_permit) { create(:plumbing, Building_Permit_Number: building.Permit, Temp_Co: true, Final_Co: true) }

    before do
      building.update(Temp_Co: true, Final_Co: true)
      electric_permit
      plumbing_permit
    end

    it 'assigns a new cofo' do
      get :new, params: { building_id: building.id }
      expect(assigns(:cofo)).to be_a_new(Cofo)
    end

    it 'assigns building permit' do
      get :new, params: { building_id: building.id }
      expect(assigns(:building_permit)).to eq(building)
    end

    it 'assigns cotypes' do
      get :new, params: { building_id: building.id }
      expect(assigns(:cotypes)).to be_present
    end

    it 'assigns appsetting' do
      get :new, params: { building_id: building.id }
      expect(assigns(:setting)).to be_an(Appsetting)
    end

    context 'when building permit allows CO creation' do
      it 'returns success' do
        get :new, params: { building_id: building.id }
        expect(response).to have_http_status(:success)
      end
    end

    context 'when building permit does not allow CO creation' do
      before { building.update(Temp_Co: false, Final_Co: false) }

      it 'redirects with error message' do
        get :new, params: { building_id: building.id }
        expect(response).to redirect_to(permit_path(building, Permit_Type: 'Building', tab: 'cofo'))
        expect(flash[:alert]).to include("can't enter a CO")
      end
    end
  end

  describe 'GET #edit' do
    it 'assigns the requested cofo' do
      get :edit, params: { id: cofo.id }
      expect(assigns(:cofo)).to eq(cofo)
    end

    it 'assigns building permit' do
      get :edit, params: { id: cofo.id }
      expect(assigns(:building_permit)).to eq(building)
    end

    it 'assigns cotypes' do
      get :edit, params: { id: cofo.id }
      expect(assigns(:cotypes)).to be_present
    end

    it 'assigns appsetting' do
      get :edit, params: { id: cofo.id }
      expect(assigns(:setting)).to be_an(Appsetting)
    end

    it 'returns success' do
      get :edit, params: { id: cofo.id }
      expect(response).to have_http_status(:success)
    end
  end

  describe 'POST #create' do
    let(:valid_attributes) {
      {
        Permit: building.Permit,
        Entry_Date: Time.current,
        Type: 'Building',
        Fee: 100.0,
        Temp: false,
        Final: true,
        Stipulations: 'Test stipulations',
        Date_Expires: 1.year.from_now,
        Payment_Date: Time.current,
        Check_Number: 'CHK123',
        Parcel: 'PARCEL123'
      }
    }

    let(:invalid_attributes) {
      {
        Permit: nil,
        Entry_Date: nil,
        Type: nil,
        Fee: nil
      }
    }

    context 'with valid parameters' do
      it 'creates a new Cofo' do
        expect {
          post :create, params: { cofo: valid_attributes }
        }.to change(Cofo, :count).by(1)
      end

      it 'increments permit number' do
        expect {
          post :create, params: { cofo: valid_attributes }
        }.to change { Permitnumber.find(1).reload.conumber }.by(1)
      end

      it 'redirects to the created cofo' do
        post :create, params: { cofo: valid_attributes }
        expect(response).to redirect_to(Cofo.last)
      end

      it 'sets flash notice' do
        post :create, params: { cofo: valid_attributes }
        expect(flash[:notice]).to eq('CO was successfully created.')
      end

      context 'when final is true' do
        it 'updates all cofos for the permit to final' do
          create(:cofo, Permit: building.Permit, Final: false)
          post :create, params: { cofo: valid_attributes.merge(Final: true) }
          expect(Cofo.where(Permit: building.Permit).pluck(:Final)).to all(be_truthy)
        end
      end
    end

    context 'with invalid parameters' do
      it 'does not create a new Cofo' do
        expect {
          post :create, params: { cofo: invalid_attributes }
        }.to_not change(Cofo, :count)
      end

      it 're-renders the new template' do
        post :create, params: { cofo: invalid_attributes }
        expect(response).to render_template(:new)
      end

      it 'returns unprocessable content status' do
        post :create, params: { cofo: invalid_attributes }
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  describe 'PATCH #update' do
    let(:new_attributes) {
      {
        Fee: 200.0,
        Final: true,
        Stipulations: 'Updated stipulations'
      }
    }

    context 'with valid parameters' do
      it 'updates the requested cofo' do
        patch :update, params: { id: cofo.id, cofo: new_attributes }
        cofo.reload
        expect(cofo.Fee).to eq(200.0)
        expect(cofo.Final).to be_truthy
      end

      it 'redirects to the cofo' do
        patch :update, params: { id: cofo.id, cofo: new_attributes }
        expect(response).to redirect_to(cofo)
      end

      it 'sets flash notice' do
        patch :update, params: { id: cofo.id, cofo: new_attributes }
        expect(flash[:notice]).to eq('CO was successfully updated.')
      end

      context 'when final is set to true' do
        let!(:other_cofo) { create(:cofo, Permit: building.Permit, Final: false) }

        it 'updates all cofos for the permit to final' do
          patch :update, params: { id: cofo.id, cofo: { Final: true } }
          expect(Cofo.where(Permit: building.Permit).pluck(:Final)).to all(be_truthy)
        end
      end

      context 'when final is set to false' do
        let!(:other_cofo) { create(:cofo, Permit: building.Permit, Final: true) }

        it 'updates all cofos for the permit to final false' do
          patch :update, params: { id: cofo.id, cofo: { Final: false } }
          expect(Cofo.where(Permit: building.Permit).pluck(:Final)).to all(be_falsey)
        end
      end
    end

    context 'with invalid parameters' do
      let(:invalid_attributes) {
        {
          Permit: nil,
          Entry_Date: nil,
          Type: nil,
          Fee: nil
        }
      }

      it 're-renders the edit template' do
        patch :update, params: { id: cofo.id, cofo: { Permit: nil } }
        expect(response).to render_template(:edit)
      end

      it 'returns unprocessable content status' do
        patch :update, params: { id: cofo.id, cofo: invalid_attributes }
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  describe 'DELETE #destroy' do
    it 'destroys the requested cofo' do
      cofo_to_destroy = create(:cofo)
      expect {
        delete :destroy, params: { id: cofo_to_destroy.id }
      }.to change(Cofo, :count).by(-1)
    end

    it 'redirects to buildings index' do
      delete :destroy, params: { id: cofo.id }
      expect(response).to redirect_to(buildings_url(only_path: true))
    end
  end

  describe 'helper methods' do
    describe '#sort_direction' do
      it 'returns asc for valid direction' do
        controller.params = { direction: 'asc' }
        expect(controller.sort_direction).to eq('asc')
      end

      it 'returns desc for valid direction' do
        controller.params = { direction: 'desc' }
        expect(controller.sort_direction).to eq('desc')
      end

      it 'returns asc for invalid direction' do
        controller.params = { direction: 'invalid' }
        expect(controller.sort_direction).to eq('asc')
      end

      it 'returns asc when no direction provided' do
        controller.params = {}
        expect(controller.sort_direction).to eq('asc')
      end
    end

    describe '#sort_column' do
      it 'returns valid column' do
        controller.params = { sort: 'Permit' }
        expect(controller.sort_column).to eq('Permit')
      end

      it 'returns Entry_Date for invalid column' do
        controller.params = { sort: 'invalid_column' }
        expect(controller.sort_column).to eq('Entry_Date')
      end

      it 'returns Entry_Date when no sort provided' do
        controller.params = {}
        expect(controller.sort_column).to eq('Entry_Date')
      end
    end
  end

  describe 'authentication' do
    # Skip authentication tests for now since we're mocking authentication
    # These would need to be tested separately without the mock
  end
end
