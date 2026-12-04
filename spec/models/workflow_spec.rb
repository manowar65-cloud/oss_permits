require 'spec_helper'

RSpec.describe Workflow, type: :model do
  it 'has a valid factory' do
    workflow = create(:workflow)
    expect(workflow).to be_valid
  end

  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:permit_type) }
    it 'validates uniqueness of name' do
      create(:workflow, name: 'UniqueWorkflow')
      duplicate = build(:workflow, name: 'UniqueWorkflow')
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:name]).to include('has already been taken')
    end
  end

  describe 'associations' do
    it { should have_many(:steps).class_name('WorkflowStep').dependent(:destroy) }
    it { should have_many(:permit_statuses).through(:steps) }
    it { should have_many(:assigned_permits).class_name('Permit').with_foreign_key('current_workflow_id') }
  end

  describe 'scopes' do
    let!(:active_workflow) { create(:workflow, is_active: true) }
    let!(:inactive_workflow) { create(:workflow, is_active: false) }

    describe '.active' do
      it 'returns only active workflows' do
        expect(Workflow.active).to include(active_workflow)
        expect(Workflow.active).not_to include(inactive_workflow)
      end
    end

    describe '.by_permit_type' do
      let!(:building_workflow) { create(:workflow, permit_type: 'Building') }
      let!(:electric_workflow) { create(:workflow, permit_type: 'Electric') }

      it 'returns workflows for specific permit type' do
        expect(Workflow.by_permit_type('Building')).to include(building_workflow)
        expect(Workflow.by_permit_type('Building')).not_to include(electric_workflow)
      end
    end
  end

  describe 'instance methods' do
    let(:workflow) { create(:workflow) }
    let(:draft_status) { create(:permit_status, :draft) }
    let(:submitted_status) { create(:permit_status, :submitted) }
    let(:under_review_status) { create(:permit_status, :under_review) }

    before do
      create(:workflow_step, workflow: workflow, permit_status: draft_status, step_order: 1)
      create(:workflow_step, workflow: workflow, permit_status: submitted_status, step_order: 2)
      create(:workflow_step, workflow: workflow, permit_status: under_review_status, step_order: 3)
    end

    describe '#initial_status' do
      it 'returns the first step status as symbol' do
        expect(workflow.initial_status).to eq(:draft)
      end

      it 'returns :draft when no steps exist' do
        workflow.steps.destroy_all
        expect(workflow.initial_status).to eq(:draft)
      end
    end

    describe '#final_statuses' do
      it 'returns array of final statuses' do
        expect(workflow.final_statuses).to eq(['issued', 'rejected', 'expired'])
      end
    end

    describe '#status_at_step' do
      it 'returns status name as symbol for given step order' do
        expect(workflow.status_at_step(1)).to eq(:draft)
        expect(workflow.status_at_step(2)).to eq(:submitted)
      end

      it 'returns nil for non-existent step' do
        expect(workflow.status_at_step(99)).to be_nil
      end
    end

    describe '#next_step_for_status' do
      it 'returns next step for given status' do
        next_step = workflow.next_step_for_status(:draft)
        expect(next_step.permit_status).to eq(submitted_status)
      end

      it 'returns nil for final status' do
        expect(workflow.next_step_for_status(:under_review)).to be_nil
      end

      it 'returns nil for non-existent status' do
        expect(workflow.next_step_for_status(:nonexistent)).to be_nil
      end
    end

    describe '#allowed_transitions_from' do
      it 'returns array of next possible statuses' do
        transitions = workflow.allowed_transitions_from(:draft)
        expect(transitions).to include(:submitted, :under_review)
      end

      it 'returns empty array for final status' do
        transitions = workflow.allowed_transitions_from(:under_review)
        expect(transitions).to be_empty
      end

      it 'returns empty array for non-existent status' do
        transitions = workflow.allowed_transitions_from(:nonexistent)
        expect(transitions).to be_empty
      end
    end

    describe '#auto_transition_delay_for' do
      let(:approved_status) { create(:permit_status, name: 'approved', sort_order: 5) }

      it 'returns delay hours for auto-transition step' do
        create(:workflow_step, :auto_transition, workflow: workflow, permit_status: approved_status, step_order: 4)
        expect(workflow.auto_transition_delay_for(:approved)).to eq(24)
      end

      it 'returns nil for non-auto-transition step' do
        expect(workflow.auto_transition_delay_for(:draft)).to be_nil
      end
    end

    describe '#requires_notification_for?' do
      let(:approved_status) { create(:permit_status, name: 'approved', sort_order: 5) }

      it 'returns true for notification-required step' do
        create(:workflow_step, :notification_required, workflow: workflow, permit_status: approved_status, step_order: 4)
        expect(workflow.requires_notification_for?(:approved)).to be true
      end

      it 'returns false for non-notification step' do
        expect(workflow.requires_notification_for?(:draft)).to be false
      end
    end

    describe '#conditions_for_status' do
      let(:approved_status) { create(:permit_status, name: 'approved', sort_order: 5) }

      it 'returns empty hash for status without conditions' do
        expect(workflow.conditions_for_status(:draft)).to eq({})
      end
    end
  end

  describe 'class methods' do
    describe '.default_for_permit_type' do
      let(:building_workflow) { create(:workflow, name: "Test Building #{SecureRandom.hex(4)}", permit_type: 'Building', is_active: true) }
      let(:inactive_building_workflow) { create(:workflow, name: "Test Building Inactive #{SecureRandom.hex(4)}", permit_type: 'Building', is_active: false) }

      it 'returns active workflow for permit type' do
        Workflow.create_default_workflows
        expect(Workflow.default_for_permit_type('Building')).to be_present
        expect(Workflow.default_for_permit_type('Building').is_active).to be true
      end

      it 'returns nil when no active workflow exists' do
        test_workflow = create(:workflow, name: "Test Building #{SecureRandom.hex(4)}", permit_type: 'Building', is_active: true)
        test_workflow.update(is_active: false)
        expect(Workflow.default_for_permit_type('Building')).to be_nil
      end
    end

    describe '.create_default_workflows' do
      it 'creates default workflows for all permit types' do
        expect { Workflow.create_default_workflows }.not_to raise_error
        expect(Workflow.by_permit_type('Building')).to be_present
        expect(Workflow.by_permit_type('Electric')).to be_present
        expect(Workflow.by_permit_type('Plumbing')).to be_present
      end

      it 'creates building workflow' do
        Workflow.create_default_workflows
        building_workflow = Workflow.find_by(permit_type: 'Building')
        expect(building_workflow).to be_present
        expect(building_workflow.steps.count).to eq(11)
      end

      it 'creates electric workflow' do
        Workflow.create_default_workflows
        electric_workflow = Workflow.find_by(permit_type: 'Electric')
        expect(electric_workflow).to be_present
        expect(electric_workflow.steps.count).to eq(11)
      end

      it 'creates plumbing workflow' do
        Workflow.create_default_workflows
        plumbing_workflow = Workflow.find_by(permit_type: 'Plumbing')
        expect(plumbing_workflow).to be_present
        expect(plumbing_workflow.steps.count).to eq(11)
      end
    end
  end
end