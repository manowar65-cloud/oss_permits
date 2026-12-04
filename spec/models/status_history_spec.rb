require 'spec_helper'

RSpec.describe StatusHistory, type: :model do
  it 'has a valid factory' do
    status_history = create(:status_history)
    expect(status_history).to be_valid
  end

  describe 'validations' do
    it { should validate_presence_of(:trackable_type) }
    it { should validate_presence_of(:trackable_id) }
    it { should validate_presence_of(:new_status) }
  end

  describe 'associations' do
    it { should belong_to(:trackable) }
    it { should belong_to(:changed_by).optional }
  end

  describe 'scopes' do
    let!(:recent_history) { create(:status_history) }
    let!(:older_history) { create(:status_history, created_at: 1.day.ago) }

    describe '.recent' do
      it 'orders by created_at descending' do
        expect(StatusHistory.recent.first).to eq(recent_history)
        expect(StatusHistory.recent.last).to eq(older_history)
      end
    end

    describe '.by_user' do
      let(:user) { create(:user) }
      let!(:user_history) { create(:status_history, :with_user, changed_by: user) }
      let!(:other_history) { create(:status_history) }

      it 'returns history for specific user' do
        expect(StatusHistory.by_user(user)).to include(user_history)
        expect(StatusHistory.by_user(user)).not_to include(other_history)
      end
    end

    describe '.for_record' do
      let(:building) { create(:building) }
      let!(:building_history) { create(:status_history, trackable: building) }
      let!(:other_history) { create(:status_history) }

      it 'returns history for specific record' do
        expect(StatusHistory.for_record(building)).to include(building_history)
        expect(StatusHistory.for_record(building)).not_to include(other_history)
      end
    end

    describe '.status_changes' do
      let!(:status_change) { create(:status_history, :status_change) }
      let!(:initial_creation) { create(:status_history) }

      it 'returns only status changes' do
        expect(StatusHistory.status_changes).to include(status_change)
        expect(StatusHistory.status_changes).not_to include(initial_creation)
      end
    end

    describe '.initial_creations' do
      let!(:status_change) { create(:status_history, :status_change) }
      let!(:initial_creation) { create(:status_history) }

      it 'returns only initial creations' do
        expect(StatusHistory.initial_creations).to include(initial_creation)
        expect(StatusHistory.initial_creations).not_to include(status_change)
      end
    end
  end

  describe 'instance methods' do
    describe '#status_changed?' do
      it 'returns true when old and new status differ' do
        history = create(:status_history, :status_change)
        expect(history.status_changed?).to be true
      end

      it 'returns false when old and new status are same' do
        history = create(:status_history, old_status: 'draft', new_status: 'draft')
        expect(history.status_changed?).to be false
      end
    end

    describe '#initial_creation?' do
      it 'returns true when old_status is nil' do
        history = create(:status_history)
        expect(history.initial_creation?).to be true
      end

      it 'returns false when old_status is present' do
        history = create(:status_history, :status_change)
        expect(history.initial_creation?).to be false
      end
    end

    describe '#changed_by_name' do
      it 'returns user name when changed_by is present' do
        user = create(:user, name: 'John Doe')
        history = create(:status_history, :with_user, changed_by: user)
        expect(history.changed_by_name).to eq('User: John Doe')
      end

      it 'returns System when changed_by is nil' do
        history = create(:status_history)
        expect(history.changed_by_name).to eq('System')
      end
    end

    describe '#formatted_change' do
      it 'formats initial creation' do
        history = create(:status_history, new_status: 'draft')
        expect(history.formatted_change).to eq('Created with status: Draft')
      end

      it 'formats status change' do
        history = create(:status_history, :status_change)
        expect(history.formatted_change).to eq('Changed from Draft to Submitted')
      end
    end
  end

  describe 'class methods' do
    describe '.audit_trail_for' do
      let(:building) { create(:building) }
      let!(:history1) { create(:status_history, trackable: building, created_at: 1.hour.ago) }
      let!(:history2) { create(:status_history, trackable: building, created_at: 30.minutes.ago) }
      let!(:other_history) { create(:status_history) }

      it 'returns audit trail for record in chronological order' do
        trail = StatusHistory.audit_trail_for(building)
        expect(trail).to eq([history2, history1])
        expect(trail).not_to include(other_history)
      end
    end

    describe '.deduplicated_for' do
      let(:building) { create(:building) }

      it 'keeps one row per status at the same minute, preferring actor and reason' do
        now = Time.current
        bare = create(:status_history, trackable: building, old_status: nil, new_status: 'issued', created_at: now, change_reason: 'Status change via workflow')
        richer = create(:status_history, :with_user, trackable: building, old_status: 'paid', new_status: 'issued', created_at: now + 1.second, change_reason: 'Status change via workflow')
        paid = create(:status_history, trackable: building, old_status: 'payment_required', new_status: 'paid', created_at: now - 1.minute)

        trail = StatusHistory.deduplicated_for(building)
        expect(trail.map(&:id)).to eq([richer.id, paid.id])
        expect(trail).not_to include(bare)
      end
    end

    describe '.changes_by_user' do
      let(:user) { create(:user) }
      let(:time_range) { 1.week.ago..Time.current }
      let!(:user_history) { create(:status_history, :with_user, changed_by: user) }
      let!(:old_history) { create(:status_history, :with_user, changed_by: user, created_at: 2.weeks.ago) }
      let!(:other_history) { create(:status_history) }

      it 'returns changes by user within time range' do
        changes = StatusHistory.changes_by_user(user, time_range)
        expect(changes).to include(user_history)
        expect(changes).not_to include(old_history)
        expect(changes).not_to include(other_history)
      end

      it 'returns all changes by user when no time range' do
        changes = StatusHistory.changes_by_user(user)
        expect(changes).to include(user_history, old_history)
        expect(changes).not_to include(other_history)
      end
    end

    describe '.status_distribution' do
      let!(:draft_history) { create(:status_history, new_status: 'draft') }
      let!(:submitted_history) { create(:status_history, new_status: 'submitted') }
      let!(:another_draft) { create(:status_history, new_status: 'draft') }

      it 'returns status distribution' do
        distribution = StatusHistory.status_distribution
        expect(distribution['draft']).to eq(2)
        expect(distribution['submitted']).to eq(1)
      end

      it 'respects time range' do
        old_history = create(:status_history, new_status: 'draft', created_at: 2.weeks.ago)
        distribution = StatusHistory.status_distribution(1.week.ago..Time.current)
        expect(distribution['draft']).to eq(2)
      end
    end
  end
end