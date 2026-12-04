require 'spec_helper'

RSpec.describe PaymentsController, type: :controller do
  let(:user) { create(:user) }
  let(:building) { create(:building) }

  before do
    allow(controller).to receive(:authenticate_user!).and_return(true)
    allow(controller).to receive(:current_user).and_return(user)
    allow(controller).to receive(:authorize!).and_return(true)
  end

  describe 'GET #show' do
    let(:payment) { create(:payment, paymentable: building, user: user) }

    it 'returns success' do
      get :show, params: { id: payment.id }
      expect(response).to have_http_status(:success)
    end

    it 'assigns @payment' do
      get :show, params: { id: payment.id }
      expect(assigns(:payment)).to eq(payment)
    end
  end

  describe 'GET #new' do
    it 'assigns @payment' do
      get :new, params: { paymentable_type: 'Building', paymentable_id: building.id }
      expect(assigns(:payment)).to be_a_new(Payment)
    end
  end
end
