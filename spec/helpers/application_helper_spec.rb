require 'spec_helper'

RSpec.describe ApplicationHelper do
  describe '#toggle_direction' do
    it 'toggles from asc to desc' do
      helper.params[:sort_2] = 'name'
      helper.params[:direction] = 'asc'
      expect(helper.toggle_direction('name')).to eq('desc')
    end

    it 'toggles from desc to asc' do
      helper.params[:sort_2] = 'name'
      helper.params[:direction] = 'desc'
      expect(helper.toggle_direction('name')).to eq('asc')
    end

    it 'returns asc for different column' do
      helper.params[:sort_2] = 'name'
      helper.params[:direction] = 'asc'
      expect(helper.toggle_direction('email')).to eq('asc')
    end
  end

  describe '#record_paid? and #staff_enter_payment?' do
    it 'treats an issued permit with no Payment row as paid' do
      permit = build(:electric, status: 10, Payment_Date: nil)
      expect(helper.record_paid?(permit)).to eq(true)
      expect(helper.staff_enter_payment?(permit)).to eq(false)
    end

    it 'treats payment-required with no payment as unpaid' do
      permit = build(:electric, status: 8, Payment_Date: nil)
      expect(helper.record_paid?(permit)).to eq(false)
      expect(helper.staff_enter_payment?(permit)).to eq(true)
    end

    it 'treats a Payment_Date as paid' do
      permit = build(:building, status: 0, Payment_Date: Date.current)
      expect(helper.record_paid?(permit)).to eq(true)
      expect(helper.staff_enter_payment?(permit)).to eq(false)
    end
  end

  describe '#paymentable_record_path' do
    it 'uses permit_path with Permit_Type for electrics' do
      electric = create(:electric)
      expect(helper.paymentable_record_path(electric)).to eq(permit_path(electric, Permit_Type: 'Electric'))
    end
  end

  describe 'ICS subscribe helpers' do
    it 'builds a path with the user token' do
      user = create(:user)
      path = helper.inspections_ics_feed_path_for(user)
      expect(path).to include(user.ics_feed_token)
      expect(path).to include("feed=#{user.id}")
    end
  end

  describe '#permit_dashboard_type' do
    it 'uses Permit_Type so a gas application is labeled Gas' do
      permit = build(:plumbing, Permit_Type: "Gas")
      expect(helper.permit_dashboard_type(permit)).to eq("Gas")
    end

    it 'falls back to the model name' do
      permit = build(:electric)
      expect(helper.permit_dashboard_type(permit)).to eq("Electric")
    end

    it 'does not use a building form Permit_Type as the route type' do
      permit = build(:building, Permit_Type: "Residential")
      expect(helper.permit_dashboard_type(permit)).to eq("Building")
    end
  end

  describe '#human_status_name' do
    it 'returns Draft for status 0' do
      expect(helper.human_status_name(0)).to eq('Draft')
    end

    it 'returns Submitted for status 1' do
      expect(helper.human_status_name(1)).to eq('Submitted')
    end

    it 'returns Under Review for status 2' do
      expect(helper.human_status_name(2)).to eq('Under Review')
    end

    it 'returns Approved for status 4' do
      expect(helper.human_status_name(4)).to eq('Approved')
    end

    it 'returns Issued for status 10' do
      expect(helper.human_status_name(10)).to eq('Issued')
    end

    it 'returns Unknown for invalid status' do
      expect(helper.human_status_name(99)).to eq('Unknown')
    end
  end

  describe '#dashboard_status_index_path' do
    it 'sends contractors to the existing permits index with the open filter' do
      allow(helper).to receive(:contractor_signed_in?).and_return(true)
      allow(helper).to receive(:current_contractor).and_return(double(LicenseType: "Electric", LicenseClass: "Master Electrician"))
      expect(helper.dashboard_status_index_path("open")).to eq(permits_path(Permit_Type: "Electric", open: 1))
    end

    it 'sends staff to the filtered permits index' do
      allow(helper).to receive(:contractor_signed_in?).and_return(false)
      allow(helper).to receive(:current_user).and_return(double(has_role?: false))
      expect(helper.dashboard_status_index_path("open")).to eq(permits_path(Permit_Type: "Electric", open: 1))
    end

    it 'uses an explicit Permit_Type for building and plumbing' do
      allow(helper).to receive(:contractor_signed_in?).and_return(true)
      allow(helper).to receive(:current_contractor).and_return(double(LicenseType: "Electric", LicenseClass: "Master Electrician"))
      expect(helper.dashboard_status_index_path("open", permit_type: "Building")).to eq(permits_path(Permit_Type: "Building", open: 1))
      expect(helper.dashboard_status_index_path("open", permit_type: "Plumbing")).to eq(permits_path(Permit_Type: "Plumbing", open: 1))
      expect(helper.dashboard_status_index_path("open", permit_type: "Gas")).to eq(permits_path(Permit_Type: "Gas", open: 1))
    end
  end

  describe "#can_start_permit_from_building?" do
    it "is true for electric, plumbing, and gas contractors" do
      allow(helper).to receive(:current_contractor).and_return(double(LicenseType: "Electric", LicenseClass: "A"))
      expect(helper.new_trade_permit_type).to eq("Electric")
      expect(helper.can_start_permit_from_building?).to be(true)

      allow(helper).to receive(:current_contractor).and_return(double(LicenseType: "Plumbing", LicenseClass: "MP"))
      expect(helper.new_trade_permit_type).to eq("Plumbing")
      expect(helper.can_start_permit_from_building?).to be(true)

      allow(helper).to receive(:current_contractor).and_return(double(LicenseType: "Gas", LicenseClass: "MG"))
      expect(helper.new_trade_permit_type).to eq("Gas")
      expect(helper.can_start_permit_from_building?).to be(true)
    end

    it "is false for building contractors" do
      allow(helper).to receive(:current_contractor).and_return(double(LicenseType: "Building", LicenseClass: "CS"))
      expect(helper.new_trade_permit_type).to eq("Building")
      expect(helper.can_start_permit_from_building?).to be(false)
    end
  end

  describe '#status_key' do
    it 'returns draft for status 0' do
      expect(helper.status_key(0)).to eq('draft')
    end

    it 'returns submitted for status 1' do
      expect(helper.status_key(1)).to eq('submitted')
    end

    it 'returns approved for status 3' do
      expect(helper.status_key(3)).to eq('approved')
    end

    it 'returns unknown for invalid status' do
      expect(helper.status_key(99)).to eq('unknown')
    end
  end

  describe '#workflow_status_color' do
    it 'returns gray for draft status string' do
      expect(helper.workflow_status_color('draft')).to eq('#6c757d')
    end

    it 'returns blue for submitted status string' do
      expect(helper.workflow_status_color('submitted')).to eq('#007bff')
    end

    it 'returns green for approved status string' do
      expect(helper.workflow_status_color('approved')).to eq('#28a745')
    end

    it 'returns red for rejected status string' do
      expect(helper.workflow_status_color('rejected')).to eq('#dc3545')
    end
  end
end
