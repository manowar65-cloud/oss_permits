require 'rails_helper'

RSpec.describe SmsService, type: :service do
  describe '.send_notification' do
    context 'when SMS is enabled via config' do
      before do
        allow(Rails.application.config).to receive(:sms_notifications_enabled).and_return(true)
      end

      it 'sends notification successfully' do
        expect(SmsService.send_notification(to: '1234567890', message: 'Test')).to be true
      end
    end

    context 'when SMS is disabled' do
      before do
        allow(Rails.application.config).to receive(:sms_notifications_enabled).and_return(false)
      end

      it 'returns false' do
        expect(SmsService.send_notification(to: '1234567890', message: 'Test')).to be false
      end
    end
  end

  describe '#send_notification' do
    let(:service) { described_class.new }

    context 'when SMS is enabled' do
      before do
        allow(Rails.application.config).to receive(:sms_notifications_enabled).and_return(true)
      end

      it 'returns true' do
        expect(service.send_notification(to: '1234567890', message: 'Test')).to be true
      end
    end

    context 'when SMS is disabled' do
      before do
        allow(Rails.application.config).to receive(:sms_notifications_enabled).and_return(false)
      end

      it 'returns false' do
        expect(service.send_notification(to: '1234567890', message: 'Test')).to be false
      end
    end
  end

  describe '#enabled?' do
    context 'when sms_notifications_enabled is true' do
      before do
        allow(Rails.application.config).to receive(:sms_notifications_enabled).and_return(true)
      end

      it 'returns true' do
        expect(described_class.new.enabled?).to be true
      end
    end

    context 'when sms_notifications_enabled is false' do
      before do
        allow(Rails.application.config).to receive(:sms_notifications_enabled).and_return(false)
      end

      it 'returns false' do
        expect(described_class.new.enabled?).to be false
      end

      it 'returns false when not set' do
        allow(Rails.application.config).to receive(:sms_notifications_enabled).and_return(nil)
        expect(described_class.new.enabled?).to be false
      end
    end
  end

  describe 'SmsLog class' do
    describe 'table exists check' do
      context 'when sms_logs table exists' do
        before do
          allow(SmsLog).to receive(:table_exists?).and_return(true)
        end

        it 'has validations' do
          expect(SmsLog.validators.map(&:attributes)).to include([:to_phone])
          expect(SmsLog.validators.map(&:attributes)).to include([:message])
        end

        it 'has status enum' do
          expect(SmsLog.respond_to?(:statuses)).to be true
        end

        it 'has recent scope' do
          expect(SmsLog.respond_to?(:recent)).to be true
        end

        it 'has failed scope' do
          expect(SmsLog.respond_to?(:failed)).to be true
        end
      end

      context 'when sms_logs table does not exist' do
        before do
          allow(SmsLog).to receive(:table_exists?).and_return(false)
        end

        it 'does not validate presence' do
          expect(SmsLog.validators).to be_empty
        end
      end
    end
  end
end
