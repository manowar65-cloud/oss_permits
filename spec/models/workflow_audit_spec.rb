require 'rails_helper'

RSpec.describe WorkflowAudit, type: :model do
  let(:user) { create(:user) }
  let(:permit) { create(:building) }
  let(:workflow) { create(:workflow) }

  describe 'associations' do
    it { should belong_to(:record) }
    it { should belong_to(:user).optional }
    it { should belong_to(:workflow).optional }
  end

  describe 'validations' do
    it { should validate_presence_of(:record_type) }
    it { should validate_presence_of(:record_id) }
    it { should validate_presence_of(:to_status) }
  end

  describe 'scopes' do
    let!(:recent_audit) { create(:workflow_audit, record: permit, created_at: Time.current) }
    let!(:old_audit) { create(:workflow_audit, record: permit, created_at: 1.week.ago) }

    describe '.recent' do
      it 'returns audits ordered by created_at desc' do
        expect(WorkflowAudit.recent.first).to eq(recent_audit)
      end
    end

    describe '.for_record' do
      it 'returns audits for specific record' do
        expect(WorkflowAudit.for_record(permit)).to include(recent_audit, old_audit)
      end
    end

    describe '.by_user' do
      let!(:user_audit) { create(:workflow_audit, record: permit, user: user) }
      let!(:other_user) { create(:user) }
      let!(:other_audit) { create(:workflow_audit, record: permit, user: other_user) }

      it 'returns audits by specific user' do
        expect(WorkflowAudit.by_user(user)).to include(user_audit)
        expect(WorkflowAudit.by_user(user)).not_to include(other_audit)
      end
    end

    describe '.in_date_range' do
      let(:start_date) { 2.days.ago }
      let(:end_date) { Time.current }

      it 'returns audits within date range' do
        expect(WorkflowAudit.in_date_range(start_date, end_date)).to include(recent_audit)
      end
    end
  end

  describe '#formatted_change' do
    context 'with from_status' do
      let(:audit) { build(:workflow_audit, from_status: 'submitted', to_status: 'approved') }
      it 'returns formatted change string' do
        expect(audit.formatted_change).to eq('Changed from Submitted to Approved')
      end
    end

    context 'without from_status' do
      let(:audit) { build(:workflow_audit, from_status: nil, to_status: 'draft') }
      it 'returns creation message' do
        expect(audit.formatted_change).to eq('Set status to Draft')
      end
    end
  end

  describe '#user_name' do
    context 'with User' do
      let(:audit) { build(:workflow_audit, user: user) }
      it 'returns user name' do
        expect(audit.user_name).to eq(user.name)
      end
    end

    context 'with nil user' do
      let(:audit) { build(:workflow_audit, user: nil) }
      it 'returns System' do
        expect(audit.user_name).to eq('System')
      end
    end
  end

  describe '#audit_info' do
    let(:audit) { create(:workflow_audit, record: permit, user: user, workflow: workflow, reason: 'Test reason') }
    
    it 'returns hash with audit details' do
      info = audit.audit_info
      expect(info[:change]).to be_present
      expect(info[:user]).to eq(user.name)
      expect(info[:workflow]).to eq(workflow.name)
      expect(info[:reason]).to eq('Test reason')
      expect(info[:timestamp]).to be_present
    end
  end
end
