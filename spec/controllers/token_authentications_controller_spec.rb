require 'spec_helper'

require 'rails_helper'

RSpec.describe TokenAuthenticationsController, type: :controller do
  let(:admin_user) { create(:user, :admin) }
  let(:regular_user) { create(:user) }
  let(:target_user) { create(:user) }

  describe 'POST #create' do
    context 'with admin user' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(admin_user)
      end

      it 'finds the target user' do
        post :create, params: { user_id: target_user.id }
        expect(assigns(:user)).to eq(target_user)
      end

      it 'redirects to user edit registration path' do
        post :create, params: { user_id: target_user.id }
        expect(response).to redirect_to(edit_user_registration_path(target_user))
      end
    end

    context 'with regular user' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(regular_user)
      end

      it 'redirects to root path' do
        post :create, params: { user_id: target_user.id }
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe 'DELETE #destroy' do
    context 'with admin user' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(admin_user)
        target_user.authentication_token = 'test_token'
        target_user.save
      end

      it 'clears the authentication token' do
        delete :destroy, params: { id: target_user.id }
        target_user.reload
        expect(target_user.authentication_token).to be_nil
      end

      it 'redirects to user edit registration path' do
        delete :destroy, params: { id: target_user.id }
        expect(response).to redirect_to(edit_user_registration_path(target_user))
      end
    end

    context 'with regular user' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(regular_user)
      end

      it 'redirects to root path' do
        delete :destroy, params: { id: target_user.id }
        expect(response).to redirect_to(root_path)
      end
    end
  end
end