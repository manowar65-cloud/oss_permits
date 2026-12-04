require 'rails_helper'

RSpec.describe EscalationService, type: :service do
  describe '.escalate' do
    let(:record) { double('Record', id: 1, overdue?: true, due_date: 3.days.ago) }

    context 'when record is not overdue' do
      before do
        allow(record).to receive(:overdue?).and_return(false)
      end

      it 'does nothing' do
        expect(EscalationService.escalate(record)).to be_nil
      end
    end

    context 'when record is overdue' do
      before do
        allow(record).to receive(:overdue?).and_return(true)
        allow(record).to receive(:due_date).and_return(3.days.ago)
        allow(record).to receive(:id).and_return(1)
        allow(record).to receive(:class).and_return(Inspection)
      end

      it 'calculates escalation level' do
        allow(EscalationService).to receive(:calculate_escalation_level).and_return(:urgent)
        allow(EscalationService).to receive(:create_escalation_notification)
        allow(EscalationService).to receive(:send_urgent_notification)
        expect(EscalationService).to receive(:calculate_escalation_level).with(record)
        EscalationService.escalate(record)
      end

      it 'creates escalation notification' do
        allow(EscalationService).to receive(:calculate_escalation_level).and_return(:urgent)
        expect(EscalationService).to receive(:create_escalation_notification).with(record, :urgent)
        EscalationService.escalate(record)
      end

      it 'logs the escalation' do
        allow(EscalationService).to receive(:calculate_escalation_level).and_return(:urgent)
        allow(EscalationService).to receive(:create_escalation_notification)
        allow(EscalationService).to receive(:send_urgent_notification)
        expect(Rails.logger).to receive(:info).with(/ESCALATION:.*escalated to level urgent/)
        EscalationService.escalate(record)
      end

      it 'sends urgent notification for urgent level' do
        allow(EscalationService).to receive(:calculate_escalation_level).and_return(:urgent)
        allow(EscalationService).to receive(:create_escalation_notification)
        expect(EscalationService).to receive(:send_urgent_notification).with(record)
        EscalationService.escalate(record)
      end

      it 'returns the escalation level' do
        allow(EscalationService).to receive(:calculate_escalation_level).and_return(:urgent)
        allow(EscalationService).to receive(:create_escalation_notification)
        allow(EscalationService).to receive(:send_urgent_notification)
        expect(EscalationService.escalate(record)).to eq(:urgent)
      end

      context 'when escalation is critical' do
        before do
          allow(EscalationService).to receive(:calculate_escalation_level).and_return(:critical)
          allow(EscalationService).to receive(:create_escalation_notification)
          allow(EscalationService).to receive(:send_critical_notification)
        end

        it 'triggers supervisor alert' do
          expect(EscalationService).to receive(:trigger_supervisor_alert).with(record)
          EscalationService.escalate(record)
        end
      end

      context 'when escalation is warning' do
        before do
          allow(EscalationService).to receive(:calculate_escalation_level).and_return(:warning)
          allow(EscalationService).to receive(:create_escalation_notification)
        end

        it 'sends warning notification' do
          expect(EscalationService).to receive(:send_warning_notification).with(record)
          EscalationService.escalate(record)
        end
      end
    end
  end

  describe '.calculate_escalation_level' do
    let(:record) { double('Record') }

    context 'when record has no due_date' do
      before do
        allow(record).to receive(:respond_to?).with(:due_date).and_return(false)
      end

      it 'returns :none' do
        expect(EscalationService.calculate_escalation_level(record)).to eq(:none)
      end
    end

    context 'when due_date is within 0-2 days overdue' do
      before do
        allow(record).to receive(:respond_to?).with(:due_date).and_return(true)
        allow(record).to receive(:due_date).and_return(1.day.ago)
      end

      it 'returns :warning' do
        expect(EscalationService.calculate_escalation_level(record)).to eq(:warning)
      end
    end

    context 'when due_date is within 3-7 days overdue' do
      before do
        allow(record).to receive(:respond_to?).with(:due_date).and_return(true)
        allow(record).to receive(:due_date).and_return(5.days.ago)
      end

      it 'returns :urgent' do
        expect(EscalationService.calculate_escalation_level(record)).to eq(:urgent)
      end
    end

    context 'when due_date is more than 7 days overdue' do
      before do
        allow(record).to receive(:respond_to?).with(:due_date).and_return(true)
        allow(record).to receive(:due_date).and_return(10.days.ago)
      end

      it 'returns :critical' do
        expect(EscalationService.calculate_escalation_level(record)).to eq(:critical)
      end
    end
  end

  describe '.create_escalation_notification' do
    let(:record) { double('Record', id: 1, due_date: Time.current) }
    let(:level) { :warning }

    context 'when InAppNotification is defined and table exists' do
      before do
        stub_const('InAppNotification', double('InAppNotification'))
        allow(InAppNotification).to receive(:table_exists?).and_return(true)
      end

      it 'does not raise error' do
        allow(EscalationService).to receive(:find_escalation_recipients).and_return([])
        expect { EscalationService.create_escalation_notification(record, level) }.not_to raise_error
      end
    end

    context 'when InAppNotification is not defined' do
      it 'does not raise error' do
        expect { EscalationService.create_escalation_notification(record, level) }.not_to raise_error
      end
    end

    context 'when table does not exist' do
      before do
        stub_const('InAppNotification', double('InAppNotification'))
        allow(InAppNotification).to receive(:table_exists?).and_return(false)
      end

      it 'does not create notifications' do
        expect(InAppNotification).not_to receive(:create!)
        EscalationService.create_escalation_notification(record, level)
      end
    end
  end

  describe '.find_escalation_recipients' do
    let(:record) { double('Record') }

    context 'when record has assigned_to' do
      let(:user) { double('User', id: 1) }

      before do
        allow(record).to receive(:respond_to?).with(:assigned_to).and_return(true)
        allow(record).to receive(:assigned_to).and_return(1)
        allow(User).to receive(:find_by).with(id: 1).and_return(user)
      end

      it 'includes assigned user' do
        recipients = EscalationService.find_escalation_recipients(record, :warning)
        expect(recipients).to include(user)
      end
    end

    context 'for critical level' do
      let(:admin_user) { double('User', id: 2) }

      before do
        allow(record).to receive(:respond_to?).with(:assigned_to).and_return(false)
        relation = double('Relation', to_a: [admin_user])
        allow(relation).to receive(:or).and_return(relation)
        allow(User).to receive(:with_role_key).and_return(relation)
      end

      it 'includes admin/manager users' do
        recipients = EscalationService.find_escalation_recipients(record, :critical)
        expect(recipients).to include(admin_user)
      end
    end

    context 'returns unique recipients' do
      let(:user) { double('User', id: 1) }

      before do
        allow(record).to receive(:respond_to?).with(:assigned_to).and_return(true)
        allow(record).to receive(:assigned_to).and_return(1)
        allow(User).to receive(:find_by).with(id: 1).and_return(user)
        relation = [user]
        allow(relation).to receive(:or).and_return(relation)
        allow(User).to receive(:with_role_key).and_return(relation)
      end

      it 'removes duplicates' do
        recipients = EscalationService.find_escalation_recipients(record, :critical)
        expect(recipients.uniq).to eq(recipients)
      end
    end
  end

  describe '.send_warning_notification' do
    let(:record) { double('Record', class: Building, id: 1) }

    it 'logs warning notification' do
      expect(Rails.logger).to receive(:info).with(/WARNING:.*for Building#1/)
      EscalationService.send_warning_notification(record)
    end
  end

  describe '.send_urgent_notification' do
    let(:record) { double('Record', class: Building, id: 1) }

    it 'logs urgent notification' do
      expect(Rails.logger).to receive(:info).with(/URGENT:.*for Building#1/)
      EscalationService.send_urgent_notification(record)
    end
  end

  describe '.send_critical_notification' do
    let(:record) { double('Record', class: Building, id: 1) }

    it 'logs critical notification' do
      expect(Rails.logger).to receive(:info).with(/CRITICAL:.*for Building#1/)
      EscalationService.send_critical_notification(record)
    end
  end

  describe '.trigger_supervisor_alert' do
    let(:record) { double('Record', class: Building, id: 1) }

    it 'logs supervisor alert' do
      expect(Rails.logger).to receive(:warn).with(/SUPERVISOR ALERT:.*requires immediate attention/)
      EscalationService.trigger_supervisor_alert(record)
    end
  end
end
