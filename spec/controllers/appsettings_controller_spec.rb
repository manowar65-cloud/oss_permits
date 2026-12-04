require 'spec_helper'

require 'rails_helper'

RSpec.describe AppsettingsController, type: :controller do
  let(:admin_user) { create(:user, :admin) }
  let(:regular_user) { create(:user) }

  before do
    Appsetting.find_by(id: 1) || Appsetting.create!(id: 1, CityName: "Test City")
  end

  describe 'GET #edit' do
    let(:appsetting) { Appsetting.find(1) }

    context 'with admin user' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(admin_user)
      end

      it 'renders the edit template' do
        get :edit, params: { id: 1 }
        expect(response).to render_template(:edit)
      end

      it 'assigns @permitsetting' do
        get :edit, params: { id: 1 }
        expect(assigns(:permitsetting)).to eq(appsetting)
      end
    end
  end

  describe 'PATCH #update' do
    let(:appsetting) { Appsetting.find(1) }

    context 'with admin user and valid params' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(admin_user)
      end

      it 'updates the appsetting' do
        patch :update, params: { id: 1, appsetting: { CityName: 'New City' } }
        appsetting.reload
        expect(appsetting.CityName).to eq('New City')
      end

      it 'redirects back to edit with notice' do
        patch :update, params: { id: 1, appsetting: { CityName: 'New City' } }
        expect(response).to redirect_to(edit_appsetting_path(1))
        expect(flash[:notice]).to eq('Settings were successfully updated.')
      end

      it 'does not accept Stripe keys from the form' do
        appsetting.update_columns(StripeSecretKey: nil, StripePublishableKey: nil, StripeWebhookSecret: nil)
        patch :update, params: {
          id: 1,
          appsetting: {
            CityName: 'New City',
            StripeSecretKey: 'sk_posted',
            StripePublishableKey: 'pk_posted',
            StripeWebhookSecret: 'whsec_posted'
          }
        }
        appsetting.reload
        expect(appsetting.StripeSecretKey).to be_blank
        expect(appsetting.StripePublishableKey).to be_blank
        expect(appsetting.StripeWebhookSecret).to be_blank
      end
    end
  end

  describe 'respond_to format' do
    context 'with HTML format' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(admin_user)
      end

      it 'responds to HTML' do
        patch :update, params: { id: 1, appsetting: { CityName: 'New City' } }
        expect(response.content_type).to include('text/html')
      end
    end
  end
end