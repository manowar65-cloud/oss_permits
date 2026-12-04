require 'spec_helper'

RSpec.describe AssessorsController, type: :controller do
  before do
    # Skip authentication for controller tests
    allow(controller).to receive(:authenticate_user!).and_return(true)
    allow(controller).to receive(:current_user).and_return(build(:user))
  end

  describe 'GET #index' do
    let!(:assessor) { create(:assessor) }

    it 'renders the index template' do
      get :index
      expect(response).to render_template(:index)
    end

    it 'assigns @assessors' do
      get :index
      expect(assigns(:assessors)).to be_a(ActiveRecord::Relation)
    end

    it 'assigns @pagy' do
      get :index
      expect(assigns(:pagy)).to be_a(Pagy)
    end

    it 'sets @permit_type to "Parcels"' do
      get :index
      expect(assigns(:permit_type)).to eq("Parcels")
    end



    context 'with XML format' do
      it 'responds with XML' do
        get :index, format: :xml
        expect(response.content_type).to include('application/xml')
      end
    end
  end

  describe 'GET #show' do
    let(:assessor) { create(:assessor) }

    it 'renders the show template' do
      get :show, params: { id: assessor.ACCOUNT_NO }
      expect(response).to render_template(:show)
    end

    it 'assigns the correct assessor' do
      get :show, params: { id: assessor.ACCOUNT_NO }
      expect(assigns(:assessor)).to eq(assessor)
    end

    it 'sets @permit_type to "Parcels"' do
      get :show, params: { id: assessor.ACCOUNT_NO }
      expect(assigns(:permit_type)).to eq("Parcels")
    end

    context 'with XML format' do
      it 'responds with XML' do
        get :show, params: { id: assessor.ACCOUNT_NO, format: :xml }
        expect(response.content_type).to include('application/xml')
      end
    end
  end

  describe 'DELETE #destroy' do
    let!(:assessor) { create(:assessor) }

    it 'destroys the assessor' do
      expect {
        delete :destroy, params: { id: assessor.ACCOUNT_NO }
      }.to change(Assessor, :count).by(-1)
    end

    it 'redirects to assessors index' do
      delete :destroy, params: { id: assessor.ACCOUNT_NO }
      expect(response).to redirect_to(assessors_path)
    end
  end

end