require 'spec_helper'

require 'rails_helper'

RSpec.describe Settings::CertificateFeesController, type: :controller do
  let(:admin_user) { create(:user, :admin) }
  let(:manager_user) { create(:user, roles: ['Manager']) }
  let(:regular_user) { create(:user) }
  let(:certificate_fee) { create(:certificate_fee) }

  describe 'GET #index' do
    context 'with admin user' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(admin_user)
      end

      it 'renders the index template' do
        get :index
        expect(response).to render_template(:index)
      end

      it 'assigns @certificate_fees' do
        get :index
        expect(assigns(:certificate_fees)).to be_a(ActiveRecord::Relation)
      end

      it 'returns successful response' do
        get :index
        expect(response).to have_http_status(:success)
      end
    end

    context 'with manager user' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(manager_user)
      end

      it 'renders the index template' do
        get :index
        expect(response).to render_template(:index)
      end
    end
  end

  describe 'GET #new' do
    context 'with admin user' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(admin_user)
      end

      it 'renders the new template' do
        get :new
        expect(response).to render_template(:new)
      end

      it 'assigns new certificate_fee' do
        get :new
        expect(assigns(:certificate_fee)).to be_a_new(CertificateFee)
      end
    end
  end

  describe 'POST #create' do
    context 'with admin user and valid params' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(admin_user)
      end

      it 'creates a new certificate_fee' do
        expect {
          post :create, params: { certificate_fee: { certificate_type: 'cofo', fee: 100.00, is_active: true } }
        }.to change(CertificateFee, :count).by(1)
      end

      it 'redirects to index with notice' do
        post :create, params: { certificate_fee: { certificate_type: 'cofo', fee: 100.00, is_active: true } }
        expect(response).to redirect_to(settings_certificate_fees_path)
        expect(flash[:notice]).to eq('Certificate fee created successfully.')
      end
    end

    context 'with admin user and invalid params' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(admin_user)
      end

      it 'does not create a new certificate_fee' do
        expect {
          post :create, params: { certificate_fee: { certificate_type: '', fee: nil } }
        }.not_to change(CertificateFee, :count)
      end

      it 'renders new template' do
        post :create, params: { certificate_fee: { certificate_type: '', fee: nil } }
        expect(response).to render_template(:new)
      end
    end
  end

  describe 'GET #edit' do
    context 'with admin user' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(admin_user)
      end

      it 'renders the edit template' do
        get :edit, params: { id: certificate_fee.id }
        expect(response).to render_template(:edit)
      end

      it 'assigns @certificate_fee' do
        get :edit, params: { id: certificate_fee.id }
        expect(assigns(:certificate_fee)).to eq(certificate_fee)
      end
    end
  end

  describe 'PATCH #update' do
    context 'with admin user and valid params' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(admin_user)
      end

      it 'updates the certificate_fee' do
        patch :update, params: { id: certificate_fee.id, certificate_fee: { fee: 200.00 } }
        certificate_fee.reload
        expect(certificate_fee.fee).to eq(200.00)
      end

      it 'redirects to index with notice' do
        patch :update, params: { id: certificate_fee.id, certificate_fee: { fee: 200.00 } }
        expect(response).to redirect_to(settings_certificate_fees_path)
        expect(flash[:notice]).to eq('Certificate fee updated successfully.')
      end
    end
  end

  describe 'DELETE #destroy' do
    context 'with admin user' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(admin_user)
      end

      it 'deletes the certificate_fee' do
        certificate_fee_to_delete = create(:certificate_fee)
        expect {
          delete :destroy, params: { id: certificate_fee_to_delete.id }
        }.to change(CertificateFee, :count).by(-1)
      end

      it 'redirects to index with notice' do
        delete :destroy, params: { id: certificate_fee.id }
        expect(response).to redirect_to(settings_certificate_fees_path)
        expect(flash[:notice]).to eq('Certificate fee deleted.')
      end
    end
  end

  describe 'access control' do
    context 'with regular user' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(regular_user)
      end

      it 'redirects to root path' do
        get :index
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq('Access denied.')
      end
    end
  end
end