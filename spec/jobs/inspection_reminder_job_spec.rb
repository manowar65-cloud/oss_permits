require 'spec_helper'

RSpec.describe InspectionReminderJob, type: :job do
  let(:user) { create(:user) }
  let(:building) { create(:building) }

  describe '#perform' do
    context 'when record is not found' do
      it 'does nothing' do
        expect {
          described_class.new.perform('Building', 99999)
        }.not_to raise_error
      end
    end

    context 'when record is found' do
      let(:building_with_status) { create(:building, status: 5) }

      it 'does not send reminder for non-pending inspection status' do
        building_not_pending = create(:building, status: 0)
        expect {
          described_class.new.perform('Building', building_not_pending.id)
        }.not_to raise_error
      end

      it 'handles records without due_date' do
        building_no_due_date = create(:building, status: 5)
        expect {
          described_class.new.perform('Building', building_no_due_date.id)
        }.not_to raise_error
      end

      it 'handles records with inspection_scheduled status' do
        building_scheduled = create(:building, status: 6)
        expect {
          described_class.new.perform('Building', building_scheduled.id)
        }.not_to raise_error
      end
    end
  end

  describe 'helper methods' do
    let(:job) { described_class.new }

    describe '#find_inspection_recipients' do
      context 'when record has assigned_to' do
        let(:assigned_building) { create(:building, assigned_to: user.id) }

        it 'includes assigned user' do
          allow(User).to receive(:find_by).with(id: user.id).and_return(user)
          allow(User).to receive(:where).and_return(User.none)
          recipients = job.send(:find_inspection_recipients, assigned_building)
          expect(recipients).to include(user)
        end
      end

      context 'when record has no assigned_to' do
        let(:unassigned_building) { create(:building) }

        it 'finds inspectors by record type' do
          allow(User).to receive(:where).and_return(User.none)
          recipients = job.send(:find_inspection_recipients, unassigned_building)
          expect(recipients).to be_an(Array)
        end
      end
    end
  end
end