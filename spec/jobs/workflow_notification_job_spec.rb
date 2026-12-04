require 'spec_helper'

RSpec.describe WorkflowNotificationJob, type: :job do
  let(:user) { create(:user) }
  let(:building) { create(:building) }

  describe '#perform' do
    context 'when record is found' do
      before do
        allow(WorkflowNotificationService).to receive(:notify)
      end

      it 'calls WorkflowNotificationService with correct parameters' do
        expect(WorkflowNotificationService).to receive(:notify).with('status_change', building, anything)
        described_class.new.perform('status_change', 'Building', building.id)
      end

      it 'handles user_id option' do
        expect(WorkflowNotificationService).to receive(:notify).with('test_notification', building, [user])
        described_class.new.perform('test_notification', 'Building', building.id, { user_id: user.id })
      end

      it 'handles role option' do
        expect(WorkflowNotificationService).to receive(:notify).with('test_notification', building, kind_of(ActiveRecord::Relation))
        described_class.new.perform('test_notification', 'Building', building.id, { role: 'Manager' })
      end

      it 'handles user_ids option' do
        expect(WorkflowNotificationService).to receive(:notify).with('test_notification', building, kind_of(ActiveRecord::Relation))
        described_class.new.perform('test_notification', 'Building', building.id, { user_ids: [user.id] })
      end

      it 'handles empty options' do
        expect(WorkflowNotificationService).to receive(:notify).with('test_notification', building, nil)
        described_class.new.perform('test_notification', 'Building', building.id, {})
      end
    end

    context 'when record is not found' do
      it 'logs a warning without raising error' do
        expect {
          described_class.new.perform('status_change', 'Building', 99999)
        }.not_to raise_error
      end

      it 'does not call WorkflowNotificationService' do
        expect(WorkflowNotificationService).not_to receive(:notify)
        described_class.new.perform('status_change', 'Building', 99999)
      end
    end

    context 'when an error occurs' do
      before do
        allow(WorkflowNotificationService).to receive(:notify).and_raise(StandardError.new('Test error'))
      end

      it 'logs an error without raising' do
        expect {
          described_class.new.perform('status_change', 'Building', building.id)
        }.not_to raise_error
      end
    end
  end
end