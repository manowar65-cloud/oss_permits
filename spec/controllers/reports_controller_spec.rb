require 'spec_helper'

require 'rails_helper'

RSpec.describe ReportsController, type: :controller do
  let(:staff) { create(:user, :clerk) }

  before do
    allow(controller).to receive(:authenticate_user!).and_return(true)
    allow(controller).to receive(:current_user).and_return(staff)
  end

  describe 'GET #index' do
    it 'renders the index template' do
      get :index
      expect(response).to render_template(:index)
    end

    it 'sets @mypermit to "Reports"' do
      get :index
      expect(assigns(:mypermit)).to eq("Reports")
    end

    it 'sets @menu' do
      get :index
      expect(assigns(:menu)).to eq([[""], [""], [""], [""], [""], ["current"]])
    end
  end

  describe 'GET #search_by' do
    it 'renders without layout' do
      get :search_by
      expect(response).to render_template(:search_by)
      expect(response).not_to render_with_layout
    end
  end



  describe 'GET #permit_fee' do
    context 'with Electric permit' do
      let(:electric) { create(:electric) }

      it 'assigns @payment' do
        get :permit_fee, params: { permittype: '1', permit: electric.Permit }
        expect(assigns(:payment)).to eq(electric)
      end

      it 'renders without layout' do
        get :permit_fee, params: { permittype: '1', permit: electric.Permit }
        expect(response).to render_template(:permit_fee)
        expect(response).not_to render_with_layout
      end
    end

    context 'with Building permit' do
      let(:building) { create(:building) }

      it 'assigns @payment' do
        get :permit_fee, params: { permittype: '2', permit: building.Permit }
        expect(assigns(:payment)).to eq(building)
      end
    end


  end

  describe 'POST #enter_misc_receipt' do
    let(:valid_params) do
      {
        Entry_Date: { year: '2023', month: '01', day: '01' },
        Name: 'Test Name',
        Street_Name: 'Test St',
        Check_Number: '123',
        Description: 'Test Desc',
        Street_Number: '123',
        Fee: '100.00'
      }
    end

    before do
      allow(controller).to receive(:print_files) { controller.head :ok }
    end

    it 'creates a Miscreceipt' do
      expect {
        post :enter_misc_receipt, params: valid_params
      }.to change(Miscreceipt, :count).by(1)
    end

    it 'prints the miscellaneous receipt' do
      post :enter_misc_receipt, params: valid_params
      expect(response).to have_http_status(:ok)
    end
  end



  describe 'POST #enter_payment' do
    let(:electric) { create(:electric) }
    let(:payment_params) do
      {
        paymentdate: { year: '2023', month: '01', day: '01' },
        permittype: '1',
        permit: electric.Permit,
        check: '123'
      }
    end

    it 'updates the permit' do
      post :enter_payment, params: payment_params
      electric.reload
      expect(electric.Payment_Date).to eq(Date.new(2023, 1, 1))
      expect(electric.Check_Number).to eq(123)
    end

    it 'redirects to reports index' do
      post :enter_payment, params: payment_params
      expect(response).to redirect_to(reports_path)
    end
  end

  describe 'POST #daily_receipts' do
    let(:payment_date) { { year: '2023', month: '01', day: '01' } }

    it 'sends CSV data' do
      post :daily_receipts, params: { paymentdate: payment_date, view: "CSV" }
      expect(response.content_type).to include('text/csv')
    end
  end

  describe 'GET #expired_co_report' do
    it 'sends CSV data' do
      get :expired_co_report
      expect(response.content_type).to include('text/csv')
    end
  end

  describe 'GET #due_ci_report' do
    it 'sends CSV data when a CI is due this month' do
      create(
        :certinspection,
        Notify_Month: Time.current.strftime("%B").upcase,
        Notify_Year: Time.current.year
      )
      get :due_ci_report
      expect(response.content_type).to include('text/csv')
    end
  end





end