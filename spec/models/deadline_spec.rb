require 'rails_helper'

RSpec.describe Deadline, type: :model do
  let(:user) { create(:user) }
  let(:permit) { create(:building) }

  describe 'associations' do
    it { should belong_to(:trackable) }
    it { should belong_to(:created_by).class_name('User').with_foreign_key('created_by_id').optional }
  end

  describe 'validations' do
    it { should validate_presence_of(:trackable_type) }
    it { should validate_presence_of(:trackable_id) }
    it { should validate_presence_of(:deadline_type) }
    it { should validate_presence_of(:due_at) }
  end

  describe 'scopes' do
    let!(:pending_deadline) { create(:deadline, trackable: permit, completed: false, due_at: 1.day.from_now) }
    let!(:completed_deadline) { create(:deadline, trackable: permit, completed: true, due_at: 1.day.ago) }
    let!(:overdue_deadline) { create(:deadline, trackable: permit, completed: false, due_at: 1.day.ago) }

    describe '.pending' do
      it 'returns deadlines that are not completed' do
        expect(Deadline.pending).to include(pending_deadline, overdue_deadline)
        expect(Deadline.pending).not_to include(completed_deadline)
      end
    end

    describe '.completed' do
      it 'returns deadlines that are completed' do
        expect(Deadline.completed).to include(completed_deadline)
        expect(Deadline.completed).not_to include(pending_deadline, overdue_deadline)
      end
    end

    describe '.overdue' do
      it 'returns pending deadlines past due date' do
        expect(Deadline.overdue).to include(overdue_deadline)
        expect(Deadline.overdue).not_to include(pending_deadline, completed_deadline)
      end
    end

    describe '.for_record' do
      it 'returns deadlines for specific record' do
        expect(Deadline.for_record(permit)).to include(pending_deadline, completed_deadline, overdue_deadline)
      end
    end
  end

  describe '#overdue?' do
    context 'when deadline is not completed and past due date' do
      let(:deadline) { build(:deadline, completed: false, due_at: 1.day.ago) }
      it 'returns true' do
        expect(deadline.overdue?).to be true
      end
    end

    context 'when deadline is completed' do
      let(:deadline) { build(:deadline, completed: true, due_at: 1.day.ago) }
      it 'returns false' do
        expect(deadline.overdue?).to be false
      end
    end

    context 'when deadline is not completed but not past due date' do
      let(:deadline) { build(:deadline, completed: false, due_at: 1.day.from_now) }
      it 'returns false' do
        expect(deadline.overdue?).to be false
      end
    end
  end

  describe '#mark_completed' do
    let(:deadline) { create(:deadline, completed: false, completed_at: nil) }

    it 'sets completed to true and sets completed_at' do
      expect {
        deadline.mark_completed
      }.to change(deadline, :completed).to(true)
       .and change(deadline, :completed_at).to be_within(1.second).of(Time.current)
    end
  end

  describe '#formatted_deadline_type' do
    let(:deadline) { build(:deadline, deadline_type: 'review_deadline') }

    it 'returns titleized deadline type' do
      expect(deadline.formatted_deadline_type).to eq('Review Deadline')
    end
  end
end
