require 'rails_helper'

RSpec.describe WorkflowNotificationService, type: :service do
  let(:building) { create(:building) }
  let(:user) { create(:user) }

  describe '.notify' do
    it 'creates service and calls send_notifications' do
      expect_any_instance_of(described_class).to receive(:send_notifications)
      described_class.notify('permit_submitted', building, [user])
    end
  end

  describe '#send_notifications' do
    let(:service) { described_class.new('permit_submitted', building, [user]) }

    context 'when notifications are enabled' do
      it 'does not raise error' do
        allow(Rails.application.config).to receive(:workflow_notifications_enabled).and_return(true)
        expect { service.send_notifications }.not_to raise_error
      end
    end

    context 'when notifications are disabled' do
      it 'does not send notifications' do
        allow(Rails.application.config).to receive(:workflow_notifications_enabled).and_return(false)
        expect_any_instance_of(described_class).not_to receive(:send_email_notifications)
        service.send_notifications
      end
    end
  end

  describe '#default_recipients' do
    let!(:manager) { create(:user, :manager) }
    let!(:clerk) { create(:user, :clerk) }

    it 'returns staff with YAML roles for permit_submitted' do
      service = described_class.new('permit_submitted', building)
      recipients = service.send(:default_recipients)
      expect(recipients).to include(manager, clerk)
      expect(recipients).not_to include(user)
    end

    context 'for permit_approved' do
      it 'includes the applicant contractor when licenses match' do
        contractor = create(:contractor, :online_access, LicenseNumber: "55111", LicenseClass: "Construction Supervisor")
        owned = create(:building, Contractor_License: "55111")
        service = described_class.new('permit_approved', owned)
        expect(service.send(:default_recipients)).to include(contractor)
      end
    end

    context 'for permit_rejected' do
      it 'returns applicants only' do
        service = described_class.new('permit_rejected', building)
        expect(service.send(:default_recipients)).to eq([])
      end
    end
  end

  describe 'logging' do
    it 'writes a WorkflowNotificationLog when sending' do
      allow(Rails.application.config).to receive(:workflow_notifications_enabled).and_return(true)
      expect {
        described_class.notify('permit_submitted', building, [user])
      }.to change(WorkflowNotificationLog, :count).by(1)
    end
  end

  describe '#notification_title' do
    it 'returns correct title for permit_submitted' do
      service = described_class.new('permit_submitted', building)
      expect(service.send(:notification_title)).to eq('New Permit Submitted')
    end

    it 'returns correct title for permit_issued' do
      service = described_class.new('permit_issued', building)
      expect(service.send(:notification_title)).to eq('Permit Issued')
    end

    it 'returns fallback for unknown type' do
      service = described_class.new('unknown_type', building)
      expect(service.send(:notification_title)).to eq('Workflow Notification')
    end
  end

  describe '#notification_message' do
    it 'generates message for permit_approved' do
      service = described_class.new('permit_approved', building)
      expect(service.send(:notification_message)).to include('approved')
    end

    it 'generates message for permit_issued' do
      service = described_class.new('permit_issued', building)
      expect(service.send(:notification_message)).to include('issued')
    end

    it 'generates message for permit_rejected' do
      service = described_class.new('permit_rejected', building)
      expect(service.send(:notification_message)).to include('rejected')
    end
  end

  describe '#sms_message' do
    it 'returns short message for permit_approved' do
      service = described_class.new('permit_approved', building)
      expect(service.send(:sms_message)).to eq('Your permit has been approved!')
    end

    it 'returns short message for permit_issued' do
      service = described_class.new('permit_issued', building)
      expect(service.send(:sms_message)).to eq('Your permit has been issued!')
    end
  end

  describe "test environment delivery" do
    it "enqueues mail for expire and does not send SMS when SMS is off" do
      allow(Rails.application.config).to receive(:workflow_notifications_enabled).and_return(true)
      allow(Rails.application.config).to receive(:sms_notifications_enabled).and_return(false)
      expect(SmsService).not_to receive(:send_notification)
      expect {
        described_class.notify("permit_expired", building, [user])
      }.to have_enqueued_job(ActionMailer::MailDeliveryJob)
    end
  end

  describe '#urgent_notification?' do
    it 'returns false for non-urgent types' do
      service = described_class.new('permit_submitted', building)
      expect(service.send(:urgent_notification?)).to be false
    end

    it 'returns true for permit_approved' do
      service = described_class.new('permit_approved', building)
      expect(service.send(:urgent_notification?)).to be true
    end

    it 'returns true for permit_issued' do
      service = described_class.new('permit_issued', building)
      expect(service.send(:urgent_notification?)).to be true
    end

    it 'returns true for permit_rejected' do
      service = described_class.new('permit_rejected', building)
      expect(service.send(:urgent_notification?)).to be true
    end
  end
end
