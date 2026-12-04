require 'spec_helper'

require 'rails_helper'

RSpec.describe TicketsController, type: :controller do
  let(:user) { create(:user) }
  let(:admin_user) { create(:user, :admin) }

  before do
    allow(controller).to receive(:authenticate_user!).and_return(true)
    allow(controller).to receive(:current_user).and_return(user)
  end

  describe 'GET #index' do
    it 'renders the index template' do
      get :index
      expect(response).to render_template(:index)
    end

    it 'returns success' do
      get :index
      expect(response).to have_http_status(:success)
    end

    it 'assigns @tickets' do
      ticket = create(:ticket)
      get :index
      expect(assigns(:tickets)).to be_a(ActiveRecord::Relation)
    end

    it 'paginates results' do
      get :index
      expect(assigns(:pagy)).to be_present
    end

    it 'returns HTML content type' do
      get :index
      expect(response.content_type).to include('text/html')
    end
  end

  describe 'sorting' do
    it 'defaults to Entry_Date ascending' do
      get :index
      expect(controller.sort_column).to eq('Entry_Date')
      expect(controller.sort_direction).to eq('asc')
    end

    it 'allows valid sort columns' do
      get :index, params: { sort: 'Parcel', direction: 'desc' }
      expect(controller.sort_column).to eq('Parcel')
      expect(controller.sort_direction).to eq('desc')
    end

    it 'rejects invalid sort columns' do
      get :index, params: { sort: 'invalid_column', direction: 'desc' }
      expect(controller.sort_column).to eq('Entry_Date')
    end

    it 'rejects invalid directions' do
      get :index, params: { sort: 'Parcel', direction: 'invalid' }
      expect(controller.sort_direction).to eq('asc')
    end
  end

  describe 'response formats' do
    it 'responds to HTML' do
      get :index
      expect(response.content_type).to include('text/html')
    end

    it 'responds to XML' do
      get :index, format: :xml
      expect(response.content_type).to include('xml')
    end

    it 'responds to CSV' do
      get :index, format: :csv
      expect(response.content_type).to include('csv')
    end

    it 'responds to PDF' do
      get :index, format: :pdf
      expect(response.content_type).to include('pdf')
    end
  end

  describe 'search functionality' do
    it 'handles Map_Lot parameter' do
      get :index, params: { Map_Lot: 'TEST123' }
      expect(assigns(:tickets)).to be_a(ActiveRecord::Relation)
    end
  end
end
