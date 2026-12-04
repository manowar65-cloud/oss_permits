require 'rails_helper'

RSpec.describe Settings::ViolationFeesController, type: :controller do
  let(:user) { create(:user, roles: ['admin']) }

  before do
    allow(controller).to receive(:authenticate_user!).and_return(true)
    allow(controller).to receive(:current_user).and_return(user)
    allow(controller).to receive(:authorize).and_return(true)
  end

  describe "GET #index" do
    it "returns a successful response" do
      get :index
      expect(response).to be_successful
    end

    it "assigns violation fees" do
      create(:violation_fee)
      get :index
      expect(assigns(:violation_fees)).to be_a(ActiveRecord::Relation)
    end
  end

  describe "GET #new" do
    it "returns a successful response" do
      get :new
      expect(response).to be_successful
    end
  end

  describe "POST #create" do
    context "with valid parameters" do
      it "creates a new violation fee" do
        expect {
          post :create, params: { violation_fee: attributes_for(:violation_fee) }
        }.to change(ViolationFee, :count).by(1)
      end

      it "redirects to index" do
        post :create, params: { violation_fee: attributes_for(:violation_fee) }
        expect(response).to redirect_to(settings_violation_fees_path)
      end
    end
  end

  describe "DELETE #destroy" do
    let!(:violation_fee) { create(:violation_fee) }

    it "deletes the violation fee" do
      expect {
        delete :destroy, params: { id: violation_fee.id }
      }.to change(ViolationFee, :count).by(-1)
    end
  end
end
