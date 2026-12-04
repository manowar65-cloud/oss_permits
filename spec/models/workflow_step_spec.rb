require 'rails_helper'

RSpec.describe WorkflowStep, type: :model do
  let(:workflow_step) { create(:workflow_step) }

  describe 'validations' do
    it 'is valid with default factory' do
      expect(workflow_step).to be_valid
    end

    it { should validate_presence_of(:step_order) }
    it { should validate_numericality_of(:step_order).only_integer.is_greater_than(0) }
    it { should validate_presence_of(:workflow_id) }
    it { should validate_presence_of(:permit_status_id) }
  end

  describe 'associations' do
    it { should belong_to(:workflow) }
    it { should belong_to(:permit_status) }
  end

  describe 'scopes' do
    let!(:ordered_step1) { create(:workflow_step, step_order: 1) }
    let!(:ordered_step2) { create(:workflow_step, step_order: 2) }
    let!(:auto_step) { create(:workflow_step, auto_transition: true) }
    let!(:notification_step) { create(:workflow_step, notification_required: true) }

    describe '.ordered' do
      it 'returns steps ordered by step_order' do
        expect(WorkflowStep.ordered.first).to eq(ordered_step1)
      end
    end

    describe '.auto_transition' do
      it 'returns only auto transition steps' do
        expect(WorkflowStep.auto_transition).to include(auto_step)
      end
    end

    describe '.notification_required' do
      it 'returns only notification required steps' do
        expect(WorkflowStep.notification_required).to include(notification_step)
      end
    end
  end

  describe 'instance methods' do
    let(:workflow) { create(:workflow) }

    describe '#next_step' do
      it 'returns next step in workflow' do
        step1 = create(:workflow_step, workflow: workflow, step_order: 1)
        step2 = create(:workflow_step, workflow: workflow, step_order: 2)
        expect(step1.next_step).to eq(step2)
      end

      it 'returns nil for last step' do
        step = create(:workflow_step, workflow: workflow, step_order: 1)
        expect(step.next_step).to be_nil
      end
    end

    describe '#previous_step' do
      it 'returns previous step in workflow' do
        step1 = create(:workflow_step, workflow: workflow, step_order: 1)
        step2 = create(:workflow_step, workflow: workflow, step_order: 2)
        expect(step2.previous_step).to eq(step1)
      end

      it 'returns nil for first step' do
        step = create(:workflow_step, workflow: workflow, step_order: 1)
        expect(step.previous_step).to be_nil
      end
    end

    describe '#can_auto_transition?' do
      it 'returns true when auto_transition is enabled and delay is set' do
        step = create(:workflow_step, auto_transition: true, transition_delay_hours: 24)
        expect(step.can_auto_transition?).to be true
      end

      it 'returns false when auto_transition is disabled' do
        step = create(:workflow_step, auto_transition: false, transition_delay_hours: 24)
        expect(step.can_auto_transition?).to be false
      end

      it 'returns false when delay is not set' do
        step = create(:workflow_step, auto_transition: true, transition_delay_hours: nil)
        expect(step.can_auto_transition?).to be false
      end
    end

    describe '#auto_transition_delay' do
      it 'returns delay in hours' do
        step = create(:workflow_step, transition_delay_hours: 24)
        expect(step.auto_transition_delay).to eq(24.hours)
      end

      it 'returns nil when no delay is set' do
        step = create(:workflow_step, transition_delay_hours: nil)
        expect(step.auto_transition_delay).to be_nil
      end
    end

    describe '#requires_notification?' do
      it 'returns true when notification is required' do
        step = create(:workflow_step, notification_required: true)
        expect(step.requires_notification?).to be true
      end

      it 'returns false when notification is not required' do
        step = create(:workflow_step, notification_required: false)
        expect(step.requires_notification?).to be false
      end
    end

    describe '#conditions_met?' do
      it 'responds to conditions_met? method' do
        expect(workflow_step).to respond_to(:conditions_met?)
      end
    end
  end

  describe 'class methods' do
    describe '.for_status' do
      it 'finds step for given workflow and status' do
        status_name = "test_status_#{SecureRandom.hex(4)}"
        workflow = create(:workflow)
        permit_status = create(:permit_status, name: status_name)
        workflow_step = create(:workflow_step, workflow: workflow, permit_status: permit_status)
        
        result = WorkflowStep.for_status(workflow, status_name)
        expect(result).to eq(workflow_step)
      end
    end
  end
end
