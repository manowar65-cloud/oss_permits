require 'spec_helper'

RSpec.describe WorkflowService, type: :service do
  let(:building) { create(:building) }
  let(:user) { create(:user) }
  let(:service) { described_class.new(building) }

  before do
    # Mock Current.user
    allow(Current).to receive(:user).and_return(user)

    # Mock AASM methods on the record
    allow(building).to receive(:can_transition_to?).and_return(true)
    allow(building).to receive(:status).and_return('draft')
    allow(building).to receive(:status_before_last_save).and_return('draft')
    allow(building).to receive(:current_workflow).and_return(create(:workflow))
    allow(building).to receive(:current_step).and_return(create(:workflow_step))
    allow(building).to receive(:aasm).and_return(double(events: []))
  end

  describe '#initialize' do
    it 'sets the record' do
      expect(service.record).to eq(building)
    end
  end

  describe '#process_status_change' do
    before do
      allow(service).to receive(:create_audit_trail)
      allow(service).to receive(:trigger_notifications)
      allow(service).to receive(:update_deadlines)
      allow(service).to receive(:check_escalation_rules)
      allow(service).to receive(:schedule_follow_up_actions)
    end

    it 'calls all processing methods' do
      service.process_status_change

      expect(service).to have_received(:create_audit_trail)
      expect(service).to have_received(:trigger_notifications)
      expect(service).to have_received(:update_deadlines)
      expect(service).to have_received(:check_escalation_rules)
      expect(service).to have_received(:schedule_follow_up_actions)
    end
  end

  describe '#can_transition_to?' do
    context 'when record cannot transition' do
      before do
        allow(building).to receive(:can_transition_to?).and_return(false)
      end

      it 'returns false' do
        expect(service.can_transition_to?(:submitted)).to be false
      end
    end

    context 'when user is not authorized' do
      before do
        allow(service).to receive(:authorized_for_transition?).and_return(false)
      end

      it 'returns false' do
        expect(service.can_transition_to?(:submitted, user)).to be false
      end
    end

    context 'when business rules fail' do
      before do
        allow(service).to receive(:business_rules_passed?).and_return(false)
      end

      it 'returns false' do
        expect(service.can_transition_to?(:approved)).to be false
      end
    end

    context 'when all checks pass' do
      before do
        allow(service).to receive(:authorized_for_transition?).and_return(true)
        allow(service).to receive(:business_rules_passed?).and_return(true)
      end

      it 'returns true' do
        expect(service.can_transition_to?(:submitted, user)).to be true
      end
    end
  end

  describe '#available_transitions' do
    let(:event1) { double(name: :submit!) }
    let(:event2) { double(name: :approve!) }

    before do
      allow(building).to receive(:aasm).and_return(double(events: [event1, event2]))
      allow(service).to receive(:can_transition_to?).with('submit', nil).and_return(true)
      allow(service).to receive(:can_transition_to?).with('approve', nil).and_return(false)
    end

    it 'returns available transitions' do
      expect(service.available_transitions).to eq([:submit!])
    end
  end

  describe '#transition_with_validation' do
    context 'when transition is not allowed' do
      before do
        allow(service).to receive(:can_transition_to?).and_return(false)
      end

      it 'returns false' do
        expect(service.transition_with_validation(:submitted)).to be false
      end
    end

    context 'when transition is allowed' do
      before do
        allow(service).to receive(:can_transition_to?).and_return(true)
        allow(building).to receive(:submitted!)
        allow(service).to receive(:create_transition_audit)
      end

      it 'performs the transition' do
        expect(service.transition_with_validation(:submitted, user, 'Test reason')).to be true
        expect(building).to have_received(:submitted!)
      end

      it 'creates audit trail' do
        service.transition_with_validation(:submitted, user, 'Test reason')
        expect(service).to have_received(:create_transition_audit).with(:submitted, user, 'Test reason')
      end
    end

    context 'when AASM raises InvalidTransition' do
      before do
        allow(service).to receive(:can_transition_to?).and_return(true)
        allow(building).to receive(:aasm).with(:default).and_return(double(current_state: 'draft'))
        allow(building).to receive(:submitted!).and_raise(AASM::InvalidTransition.new(building, :submitted, :default, []))
      end

      it 'returns false and logs error' do
        expect(Rails.logger).to receive(:error).with(/Invalid workflow transition/)
        expect(service.transition_with_validation(:submitted)).to be false
      end
    end
  end

  describe '#calculate_deadlines' do
    let(:workflow) { create(:workflow) }
    let(:step) { create(:workflow_step, transition_delay_hours: 24) }

    before do
      allow(building).to receive(:current_workflow).and_return(workflow)
      allow(building).to receive(:current_step).and_return(step)
      allow(building).to receive(:permit_type).and_return('Building')
      allow(building).to receive(:created_at).and_return(Time.current)
    end

    it 'calculates auto transition deadline' do
      deadlines = service.calculate_deadlines
      expect(deadlines[:auto_transition]).to be_within(1.second).of(Time.current + 24.hours)
    end

    it 'calculates review deadline for building' do
      deadlines = service.calculate_deadlines
      expect(deadlines[:review_deadline]).to be_within(1.second).of(Time.current + 5.days)
    end

    it 'calculates inspection deadline' do
      deadlines = service.calculate_deadlines
      expect(deadlines[:inspection_deadline]).to be_within(1.second).of(Time.current + 10.days)
    end

    it 'calculates approval deadline' do
      deadlines = service.calculate_deadlines
      expect(deadlines[:approval_deadline]).to be_within(1.second).of(Time.current + 15.days)
    end

    it 'returns empty hash when no workflow' do
      allow(building).to receive(:current_workflow).and_return(nil)
      expect(service.calculate_deadlines).to eq({})
    end
  end

  describe 'private methods' do
    describe '#create_audit_trail' do
      it 'calls AuditTrailService.create' do
        expect(AuditTrailService).to receive(:create).with(
          action: 'status_changed',
          record: building,
          old_value: 'draft',
          new_value: 'draft',
          user: user,
          metadata: {
            workflow_id: building.current_workflow_id,
            step_id: building.current_step&.id
          }
        )

        service.send(:create_audit_trail)
      end
    end

    describe '#trigger_notifications' do
      before do
        allow(service).to receive(:notification_type_for_status).and_return('permit_submitted')
        allow(service).to receive(:recipients_for_status).and_return([user])
        allow(WorkflowNotificationService).to receive(:notify)
      end

      it 'calls WorkflowNotificationService.notify' do
        service.send(:trigger_notifications)

        expect(WorkflowNotificationService).to have_received(:notify).with(
          'permit_submitted',
          building,
          [user]
        )
      end
    end

    describe '#authorized_for_transition?' do
      context 'for submitted transition' do
        it 'allows contractor or admin' do
          allow(user).to receive(:contractor?).and_return(true)
          expect(service.send(:authorized_for_transition?, :submitted, user)).to be true

          allow(user).to receive(:contractor?).and_return(false)
          allow(user).to receive(:admin?).and_return(true)
          expect(service.send(:authorized_for_transition?, :submitted, user)).to be true
        end
      end

      context 'for approved transition' do
        it 'allows admin, manager, or qualified inspector' do
          allow(user).to receive(:admin?).and_return(true)
          expect(service.send(:authorized_for_transition?, :approved, user)).to be true

          allow(user).to receive(:admin?).and_return(false)
          allow(user).to receive(:manager?).and_return(true)
          expect(service.send(:authorized_for_transition?, :approved, user)).to be true
        end
      end
    end

    describe '#business_rules_passed?' do
      context 'for approved transition' do
        it 'checks inspection and documents' do
          allow(building).to receive(:inspection_passed?).and_return(true)
          allow(building).to receive(:documents_complete?).and_return(true)
          expect(service.send(:business_rules_passed?, :approved)).to be true

          allow(building).to receive(:inspection_passed?).and_return(false)
          expect(service.send(:business_rules_passed?, :approved)).to be false
        end
      end

      context 'for issued transition' do
        it 'checks payment and approval' do
          allow(building).to receive(:payment_received?).and_return(true)
          allow(building).to receive(:approved_at).and_return(Time.current)
          expect(service.send(:business_rules_passed?, :issued)).to be true

          allow(building).to receive(:payment_received?).and_return(false)
          expect(service.send(:business_rules_passed?, :issued)).to be false
        end
      end
    end

    describe '#notification_type_for_status' do
      it 'returns correct notification type' do
        expect(service.send(:notification_type_for_status, :submitted)).to eq('permit_submitted')
        expect(service.send(:notification_type_for_status, :approved)).to eq('permit_approved')
        expect(service.send(:notification_type_for_status, :issued)).to eq('permit_issued')
      end
    end

    describe '#calculate_review_deadline' do
      before do
        allow(building).to receive(:created_at).and_return(Time.current)
      end

      it 'calculates deadline based on permit type' do
        allow(building).to receive(:permit_type).and_return('Building')
        deadline = service.send(:calculate_review_deadline)
        expect(deadline).to be_within(1.second).of(Time.current + 5.days)

        allow(building).to receive(:permit_type).and_return('Electric')
        deadline = service.send(:calculate_review_deadline)
        expect(deadline).to be_within(1.second).of(Time.current + 3.days)
      end
    end
  end
end