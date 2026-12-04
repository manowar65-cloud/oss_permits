require 'rails_helper'

RSpec.describe CertinspectionsController, type: :controller do
  let(:user) { create(:user, :admin) }

  before do
    allow(controller).to receive(:authenticate_user!).and_return(true)
    allow(controller).to receive(:current_user).and_return(user)
    allow(controller).to receive(:authorize!).and_return(true)
  end

  describe 'GET #index' do
    it 'renders the index template' do
      get :index
      expect(response).to render_template(:index)
    end

    it 'assigns @permit_type' do
      get :index
      expect(assigns(:permit_type)).to eq("Certificate of Inspections")
    end

    it 'assigns certinspections' do
      get :index
      expect(assigns(:certinspections)).to be_a(ActiveRecord::Relation)
    end
  end

  describe 'GET #new' do
    it 'renders the new template' do
      get :new
      expect(response).to render_template(:new)
    end

    it 'assigns a new certinspection' do
      get :new
      expect(assigns(:certinspection)).to be_a_new(Certinspection)
    end
  end
end