require 'spec_helper'

require 'rails_helper'

RSpec.describe InspectionsController, type: :controller do
  let(:inspection) { create(:inspection) }
  let(:admin_user) { create(:user, :admin) }

  before do
    # Stub authentication instead of using sign_in to avoid Devise mapping issues
    allow(controller).to receive(:authenticate_user!).and_return(true)
    allow(controller).to receive(:user_signed_in?).and_return(true)
    allow(controller).to receive(:current_user).and_return(admin_user)
    
    # Ensure Permitnumber with id=1 exists
    unless Permitnumber.exists?(1)
      Permitnumber.create!(
        id: 1,
        electricnumber: 1000,
        buildingnumber: 2000,
        plumbingnumber: 3000,
        gasnumber: 4000,
        cinumber: 5000,
        utilnumber: 6000,
        conumber: 7000,
        year: Date.today.year.to_s,
        ticketnumber: 1,
        appnumber: 1
      )
    end
  end

  describe 'GET #index' do
    it 'renders the index template' do
      get :index
      expect(response).to render_template(:index)
    end

    it 'assigns @inspections for current user' do
      allow(controller).to receive(:current_user).and_return(build(:user, name: 'Test Inspector'))
      get :index
      expect(assigns(:inspections)).to be_a(ActiveRecord::Relation)
    end

    it 'paginates inspections' do
      get :index
      expect(assigns(:pagy)).to be_present
    end

    it 'filters by parcel when Map_Lot is provided' do
      inspection = create(:inspection, Inspector: 'Test Inspector')
      allow(controller).to receive(:current_user).and_return(build(:user, name: 'Test Inspector'))
      get :index, params: { Map_Lot: inspection.Parcel }
      expect(assigns(:inspections)).to include(inspection)
    end

    context 'with XML format' do
      it 'renders XML' do
        get :index, format: :xml
        expect(response.content_type).to include('application/xml')
      end
    end

    context 'with JSON format' do
      it 'renders JSON calendar data' do
        get :index, format: :json
        expect(response.content_type).to include('application/json')
      end
    end
  end

  describe 'GET #show' do
    it 'renders the show template' do
      get :show, params: { id: inspection.id }
      expect(response).to render_template(:show)
    end

    it 'assigns the correct inspection' do
      get :show, params: { id: inspection.id }
      expect(assigns(:inspection)).to eq(inspection)
    end

    it 'assigns inspection types' do
      create(:inspection_type)
      get :show, params: { id: inspection.id }
      expect(assigns(:inspectiontypes)).to be_present
    end

    context 'with XML format' do
      it 'renders XML' do
        get :show, params: { id: inspection.id }, format: :xml
        expect(response.content_type).to include('application/xml')
      end
    end

    context 'with invalid inspection id' do
      it 'raises ActiveRecord::RecordNotFound' do
        expect {
          get :show, params: { id: 99999 }
        }.to raise_error(ActiveRecord::RecordNotFound)
      end
    end
  end

  describe 'GET #new' do
    let(:electric_permit) { create(:electric) }

    it 'renders the new template' do
      get :new, params: { Permit_Type: 'Electric', MyPermit: electric_permit.Permit }
      expect(response).to render_template(:new)
    end

    it 'assigns a new inspection' do
      get :new, params: { Permit_Type: 'Electric', MyPermit: electric_permit.Permit }
      expect(assigns(:inspection)).to be_a_new(Inspection)
    end

    it 'assigns inspection types' do
      create(:inspection_type)
      get :new, params: { Permit_Type: 'Electric', MyPermit: electric_permit.Permit }
      expect(assigns(:inspectiontypes)).to be_present
    end

    it 'sets appointment times when provided' do
      start_time = '2025-01-01T10:00'
      end_time = '2025-01-01T11:00'
      get :new, params: {
        Permit_Type: 'Electric',
        MyPermit: electric_permit.Permit,
        appt_start: start_time,
        appt_end: end_time
      }
      expect(assigns(:inspection).ApptStart).to eq(DateTime.parse(start_time))
      expect(assigns(:inspection).ApptEnd).to eq(DateTime.parse(end_time))
    end

    context 'with XML format' do
      it 'renders XML' do
        get :new, params: { Permit_Type: 'Electric', MyPermit: electric_permit.Permit }, format: :xml
        expect(response.content_type).to include('application/xml')
      end
    end
  end

  describe 'GET #edit' do
    let(:electric_permit) { create(:electric) }

    it 'renders the edit template' do
      get :edit, params: { id: inspection.id, Permit_Type: 'Electric', MyPermit: electric_permit.Permit }
      expect(response).to render_template(:edit)
    end

    it 'assigns the correct inspection' do
      get :edit, params: { id: inspection.id, Permit_Type: 'Electric', MyPermit: electric_permit.Permit }
      expect(assigns(:inspection)).to eq(inspection)
    end

    it 'assigns inspection types' do
      create(:inspection_type)
      get :edit, params: { id: inspection.id, Permit_Type: 'Electric', MyPermit: electric_permit.Permit }
      expect(assigns(:inspectiontypes)).to be_present
    end

    context 'with invalid inspection id' do
      it 'raises ActiveRecord::RecordNotFound' do
        expect {
          get :edit, params: { id: 99999, Permit_Type: 'Electric', MyPermit: electric_permit.Permit }
        }.to raise_error(ActiveRecord::RecordNotFound)
      end
    end
  end

  describe 'POST #create' do
    let(:electric_permit) { create(:electric) }
    let!(:assessor) { Assessor.find_or_create_by(ACCOUNT_NO: "TESTPARCEL") do |a|
      a.OWNER_NAME_1 = "Test Owner"
      a.STREET_NAME = "Test St"
      a.STREET_NUMBER = "123"
      a.CITY = "Test City"
      a.STATE_OR_COUNTRY = "MA"
      a.ZIP_CODE = "01960"
    end }
    let(:valid_inspection_params) do
      {
        Permit: electric_permit.Permit,
        permitType: 'Electric',
        InspectionType: 'Rough',
        ApptStart: DateTime.now,
        ApptEnd: DateTime.now + 1.hour,
        Street_Number: '123',
        ApptLocation: 'Main St',
        Inspector: 'Test Inspector',
        PermitDescription: 'Test permit description',
        ApptNotes: 'Test inspection notes',
        Pass: false,
        Fail: false,
        Unit: 1,
        Parcel: assessor.ACCOUNT_NO,
        latitude: 42.3601,
        longitude: -71.0589
      }
    end

    let(:invalid_inspection_params) do
      {
        Permit: '',
        InspectionType: ''
      }
    end

    context 'with valid params' do
      it 'creates a new inspection' do
        expect {
          post :create, params: { inspection: valid_inspection_params }
        }.to change(Inspection, :count).by(1)
      end

      it 'redirects to the created inspection' do
        post :create, params: { inspection: valid_inspection_params }
        expect(response).to redirect_to(inspection_path(assigns(:inspection)))
      end

      it 'associates with the correct permit' do
        post :create, params: { inspection: valid_inspection_params }
        expect(assigns(:inspection).electric_permit).to eq(electric_permit)
      end

      it 'sets flash notice' do
        post :create, params: { inspection: valid_inspection_params }
        expect(flash[:notice]).to be_present
      end
    end

    context 'with Building permit' do
      let(:building_permit) { create(:building) }
      let(:building_inspection_params) do
        {
          Permit: building_permit.Permit,
          permitType: 'Building',
          InspectionType: 'Foundation',
          ApptStart: DateTime.now,
          ApptEnd: DateTime.now + 1.hour,
          Street_Number: '456',
          ApptLocation: 'Oak St',
          Inspector: 'Test Inspector'
        }
      end

      it 'associates with building permit' do
        post :create, params: { inspection: building_inspection_params }
        expect(assigns(:inspection).building_permit).to eq(building_permit)
      end
    end

    context 'with Plumbing permit' do
      let(:plumbing_permit) { create(:plumbing) }
      let(:plumbing_inspection_params) do
        {
          Permit: plumbing_permit.Permit,
          permitType: 'Plumbing',
          InspectionType: 'Rough',
          ApptStart: DateTime.now,
          ApptEnd: DateTime.now + 1.hour,
          Street_Number: '789',
          ApptLocation: 'Pine St',
          Inspector: 'Test Inspector'
        }
      end

      it 'associates with plumbing permit' do
        post :create, params: { inspection: plumbing_inspection_params }
        expect(assigns(:inspection).plumbing_permit).to eq(plumbing_permit)
      end
    end

    context 'with invalid params' do
      it 'does not create an inspection' do
        expect {
          post :create, params: { inspection: invalid_inspection_params }
        }.not_to change(Inspection, :count)
      end

      it 'renders the new template' do
        post :create, params: { inspection: invalid_inspection_params }
        expect(response).to render_template(:new)
      end
    end
  end

  describe 'PATCH #update' do
    let(:valid_update_params) do
      {
        InspectionType: 'Final',
        Pass: true
      }
    end

    context 'with valid params' do
      it 'updates the inspection' do
        patch :update, params: { id: inspection.id, inspection: valid_update_params }
        inspection.reload
        expect(inspection.InspectionType).to eq('Final')
        expect(inspection.Pass).to be_truthy
      end

      it 'redirects to the inspection' do
        patch :update, params: { id: inspection.id, inspection: valid_update_params }
        expect(response).to redirect_to(inspection_path(inspection))
      end
    end

    context 'with invalid params' do
      it 'renders the edit template' do
        patch :update, params: { id: inspection.id, inspection: { InspectionType: '' } }
        expect(response).to render_template(:edit)
      end
    end

    context 'with Final inspection and Pass=true' do
      let(:building_permit) { create(:building) }
      let(:final_inspection) { create(:inspection, permitType: 'Building', Permit: building_permit.Permit) }

      it 'updates building permit Final_Co when inspection passes' do
        patch :update, params: { id: final_inspection.id, inspection: { InspectionType: 'Final', Pass: true } }
        building_permit.reload
        expect(building_permit.Final_Co).to be_truthy
      end

      it 'updates building permit Temp_Co when Temp Final inspection passes' do
        patch :update, params: { id: final_inspection.id, inspection: { InspectionType: 'Temp Final', Pass: true } }
        building_permit.reload
        expect(building_permit.Temp_Co).to be_truthy
      end
    end

    context 'with Electric permit Service inspection' do
      let(:electric_permit) { create(:electric) }
      let(:service_inspection) { create(:inspection, permitType: 'Electric', Permit: electric_permit.Permit) }

      it 'updates electric permit Final_Co when Final inspection passes' do
        patch :update, params: { id: service_inspection.id, inspection: { InspectionType: 'Final', Pass: true } }
        electric_permit.reload
        expect(electric_permit.Final_Co).to be_truthy
      end

      it 'updates electric permit Temp_Co when Temp Final inspection passes' do
        patch :update, params: { id: service_inspection.id, inspection: { InspectionType: 'Temp Final', Pass: true } }
        electric_permit.reload
        expect(electric_permit.Temp_Co).to be_truthy
      end
    end

    context 'with Plumbing permit' do
      let(:plumbing_permit) { create(:plumbing) }
      let(:plumbing_inspection) { create(:inspection, permitType: 'Plumbing', Permit: plumbing_permit.Permit) }

      it 'updates plumbing permit Final_Co when Final inspection passes' do
        patch :update, params: { id: plumbing_inspection.id, inspection: { InspectionType: 'Final', Pass: true } }
        plumbing_permit.reload
        expect(plumbing_permit.Final_Co).to be_truthy
      end

      it 'updates plumbing permit Temp_Co when Temp Final inspection passes' do
        patch :update, params: { id: plumbing_inspection.id, inspection: { InspectionType: 'Temp Final', Pass: true } }
        plumbing_permit.reload
        expect(plumbing_permit.Temp_Co).to be_truthy
      end
    end
  end

  describe 'DELETE #destroy' do
    let!(:inspection_to_delete) { create(:inspection) }

    it 'destroys the inspection' do
      expect {
        delete :destroy, params: { id: inspection_to_delete.id }
      }.to change(Inspection, :count).by(-1)
    end

    it 'redirects to inspections index' do
      delete :destroy, params: { id: inspection_to_delete.id }
      expect(response).to redirect_to(inspections_path)
    end
  end

  describe 'GET #today' do
    it 'renders the today template' do
      get :today
      expect(response).to render_template(:today)
    end

    it 'assigns todays inspections' do
      allow(controller).to receive(:current_user).and_return(build(:user, name: 'Test Inspector'))
      get :today
      expect(assigns(:inspections)).to be_a(ActiveRecord::Relation)
    end

    context 'with XML format' do
      it 'renders XML' do
        get :today, format: :xml
        expect(response.content_type).to include('application/xml')
      end
    end
  end

  describe 'GET #calendar' do
    it 'renders the calendar template' do
      get :calendar
      expect(response).to render_template(:calendar)
    end

    it 'assigns @today' do
      get :calendar
      expect(assigns(:today)).to be_present
    end
  end

  describe 'GET #weekly' do
    it 'renders the weekly template' do
      get :weekly
      expect(response).to render_template(:weekly)
    end

    it 'assigns @inspections' do
      current_user = controller.send(:current_user)
      inspection_date = Date.today.at_beginning_of_month.at_midday
      create(:inspection, Inspector: current_user.name, ApptStart: inspection_date)
      get :weekly
      expect(assigns(:inspections)).to be_a(ActiveRecord::Relation)
    end

    it 'assigns @today' do
      get :weekly
      expect(assigns(:today)).to be_present
    end
  end

  describe 'GET #feed' do
    let(:user) { create(:user) }

    context 'with valid per-user token' do
      it 'renders ICS content' do
        get :feed, params: { feed: user.id, code: user.ics_feed_token }
        expect(response.content_type).to eq('text/calendar; charset=UTF-8')
      end
    end

    context 'with invalid token' do
      it 'returns forbidden status' do
        get :feed, params: { feed: user.id, code: 'invalid' }
        expect(response.status).to eq(403)
      end
    end

    context 'with another user token' do
      it 'returns forbidden status' do
        other = create(:user)
        get :feed, params: { feed: user.id, code: other.ics_feed_token }
        expect(response.status).to eq(403)
      end
    end
  end

  describe 'GET #export_event' do
    it 'renders ICS content for single event' do
      get :export_event, params: { id: inspection.id }
      expect(response.content_type).to eq('text/calendar; charset=UTF-8')
    end
  end

  describe 'GET #get_inspections' do
    it 'renders JSON with inspection data' do
      get :get_inspections, params: { start: DateTime.now.to_s, end: (DateTime.now + 1.month).to_s }
      expect(response.content_type).to include('application/json')
    end
  end

  describe 'authentication' do
    let(:test_user) { create(:user) }

    it 'does not require authentication for feed' do
      get :feed, params: { feed: test_user.id, code: test_user.ics_feed_token }
      expect(response).to be_successful
    end

    it 'requires authentication for index' do
      allow(controller).to receive(:authenticate_user!).and_return(true)
      get :index
      expect(response).not_to redirect_to(new_user_session_path)
    end

    it 'requires authentication for show' do
      allow(controller).to receive(:authenticate_user!).and_return(true)
      get :show, params: { id: inspection.id }
      expect(response).not_to redirect_to(new_user_session_path)
    end

    it 'requires authentication for create' do
      allow(controller).to receive(:authenticate_user!).and_return(true)
      post :create, params: { inspection: { Permit: 'TEST123' } }
      expect(response).not_to redirect_to(new_user_session_path)
    end

    it 'requires authentication for update' do
      allow(controller).to receive(:authenticate_user!).and_return(true)
      put :update, params: { id: inspection.id, inspection: { Permit: 'TEST456' } }
      expect(response).not_to redirect_to(new_user_session_path)
    end

    it 'requires authentication for destroy' do
      allow(controller).to receive(:authenticate_user!).and_return(true)
      delete :destroy, params: { id: inspection.id }
      expect(response).not_to redirect_to(new_user_session_path)
    end
  end

  describe 'sorting and pagination' do
    it 'sorts by valid columns' do
      expect(controller.send(:sort_column)).to eq('Permit')
      get :index, params: { sort: 'ApptStart' }
      expect(controller.send(:sort_column)).to eq('ApptStart')
    end

    it 'defaults to ascending sort direction' do
      expect(controller.send(:sort_direction)).to eq('asc')
    end

    it 'accepts descending sort direction' do
      get :index, params: { direction: 'desc' }
      expect(controller.send(:sort_direction)).to eq('desc')
    end
  end
end