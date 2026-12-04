require 'rails_helper'

RSpec.describe AuditTrailService, type: :service do
  describe '.create' do
    let(:user) { create(:user) }
    let(:record) { create(:building) }

    context 'when AuditLog is not defined' do
      let(:params) do
        {
          action: 'status_changed',
          record: record,
          old_value: 'draft',
          new_value: 'submitted',
          user: user,
          metadata: { reason: 'Submitted by contractor' }
        }
      end

      it 'returns audit entry hash' do
        result = AuditTrailService.create(params)
        expect(result).to be_a(Hash)
      end

      it 'includes action in audit entry' do
        result = AuditTrailService.create(params)
        expect(result[:action]).to eq('status_changed')
      end

      it 'includes user info' do
        result = AuditTrailService.create(params)
        expect(result[:user_id]).to eq(user.id)
        expect(result[:user_name]).to eq(user.name)
      end

      it 'includes timestamp' do
        result = AuditTrailService.create(params)
        expect(result[:timestamp]).to be_a(Time)
      end
    end

    context 'with nil user' do
      let(:params_no_user) do
        {
          action: 'created',
          record: record,
          old_value: nil,
          new_value: 'draft',
          user: nil
        }
      end

      it 'uses System as user_name' do
        result = AuditTrailService.create(params_no_user)
        expect(result[:user_name]).to eq('System')
      end
    end

    context 'with empty metadata' do
      let(:params_empty_metadata) do
        {
          action: 'created',
          record: record,
          old_value: nil,
          new_value: 'draft',
          user: user,
          metadata: nil
        }
      end

      it 'defaults to empty hash' do
        result = AuditTrailService.create(params_empty_metadata)
        expect(result[:metadata]).to eq({})
      end
    end

    context 'for non-status_changed action' do
      let(:params_created) do
        {
          action: 'created',
          record: record,
          old_value: nil,
          new_value: 'draft',
          user: user
        }
      end

      it 'does not try to create status_histories' do
        expect { AuditTrailService.create(params_created) }.not_to raise_error
      end
    end

    it 'does not insert a second status_histories row for status_changed' do
      record = create(:building)
      expect {
        AuditTrailService.create(
          action: 'status_changed',
          record: record,
          old_value: 0,
          new_value: 1,
          user: create(:user)
        )
      }.not_to change { record.status_histories.count }
    end
  end

  describe '.status_symbol_for_value' do
    it 'returns nil for nil value' do
      expect(AuditTrailService.send(:status_symbol_for_value, Building, nil)).to be_nil
    end

    it 'returns string for integer value' do
      result = AuditTrailService.send(:status_symbol_for_value, Building, 0)
      expect(result).to be_a(String)
    end
  end

  describe '.extract_ip_address' do
    it 'returns nil' do
      expect(AuditTrailService.send(:extract_ip_address, nil)).to be_nil
    end
  end

  describe '.extract_user_agent' do
    it 'returns nil' do
      expect(AuditTrailService.send(:extract_user_agent, nil)).to be_nil
    end
  end
end
