require 'spec_helper'

RSpec.describe DoctypesController, type: :controller do
  let(:user) { create(:user) }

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

    it 'assigns @doctypes' do
      get :index
      expect(assigns(:doctypes)).to be_a(ActiveRecord::Relation)
    end
  end

  describe 'GET #show' do
    let(:doctype) { create(:doctype) }

    it 'returns success' do
      get :show, params: { id: doctype.id }
      expect(response).to have_http_status(:success)
    end

    it 'assigns @doctype' do
      get :show, params: { id: doctype.id }
      expect(assigns(:doctype)).to eq(doctype)
    end
  end

  describe 'GET #new' do
    it 'returns success' do
      get :new
      expect(response).to have_http_status(:success)
    end

    it 'assigns @doctype' do
      get :new
      expect(assigns(:doctype)).to be_a_new(Doctype)
    end
  end
end
