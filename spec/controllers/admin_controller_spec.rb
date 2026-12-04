require 'rails_helper'

RSpec.describe AdminController, type: :controller do
  describe 'GET #account' do
    let(:user) { create(:user) }

    before do
      allow(controller).to receive(:authenticate_user!).and_return(true)
      allow(controller).to receive(:current_user).and_return(user)
    end

    it 'renders the account template' do
      get :account
      expect(response).to render_template('admin/account')
    end

    it 'assigns current user to @user' do
      get :account
      expect(assigns(:user)).to eq(user)
    end
  end
end