require 'spec_helper'

RSpec.describe User, type: :model do
  it 'has a valid factory' do
    user = create(:user)
    expect(user).to be_valid
  end

  describe 'validations' do
    it { should validate_presence_of(:email) }
    it { should validate_presence_of(:name) }

    it 'validates uniqueness of email case insensitively' do
      user = create(:user)
      duplicate_user = build(:user, email: user.email.upcase)
      expect(duplicate_user).not_to be_valid
      expect(duplicate_user.errors[:email]).to include('has already been taken')
    end
  end

  describe 'lockable' do
    it 'locks and unlocks access' do
      user = create(:user)
      user.lock_access!
      expect(user.reload.access_locked?).to be true
      user.unlock_access!
      expect(user.reload.access_locked?).to be false
    end
  end

  describe '#admin?' do
    it 'returns true for admin users' do
      user = create(:user, :admin)
      expect(user.admin?).to be true
    end

    it 'returns false for regular users' do
      user = create(:user)
      expect(user.admin?).to be false
    end
  end

  describe '#manager?' do
    it 'returns true for Manager role' do
      user = create(:user, :manager)
      expect(user.manager?).to be true
    end

    it 'returns false for regular users' do
      user = create(:user)
      expect(user.manager?).to be false
    end
  end

  describe '#contractor?' do
    it 'returns true for Online role' do
      user = create(:user, roles: ['Online'])
      expect(user.contractor?).to be true
    end

    it 'returns false for regular users' do
      user = create(:user)
      expect(user.contractor?).to be false
    end
  end

  describe '.with_roles' do
    it 'finds users by YAML roles column, not a role attribute' do
      manager = create(:user, :manager)
      clerk = create(:user, :clerk)
      expect(User.with_roles('Manager')).to include(manager)
      expect(User.with_roles('Manager')).not_to include(clerk)
    end

    it 'maps inspector to specialty roles' do
      electric = create(:user, :electric_inspector)
      expect(User.with_role_key(:inspector)).to include(electric)
    end
  end

  describe 'ics feed token' do
    it 'assigns a token on create' do
      user = create(:user)
      expect(user.ics_feed_token).to be_present
    end

    it 'matches only the user token' do
      user = create(:user)
      other = create(:user)
      expect(user.ics_feed_token_matches?(user.ics_feed_token)).to be true
      expect(user.ics_feed_token_matches?(other.ics_feed_token)).to be false
      expect(user.ics_feed_token_matches?(nil)).to be false
    end

    it 'rotates to a new token' do
      user = create(:user)
      original = user.ics_feed_token
      user.rotate_ics_feed_token!
      expect(user.ics_feed_token).to be_present
      expect(user.ics_feed_token).not_to eq(original)
    end
  end

  describe '#assigned_permits' do
    it 'returns overdue and attention collections' do
      user = create(:user, :manager)
      set = user.assigned_permits
      expect(set.overdue).to be_an(Array)
      expect(set.requires_attention).to be_an(Array)
    end

    it 'limits inspectors to their specialty' do
      user = create(:user, :electric_inspector)
      expect(user.assigned_permit_classes).to eq([Electric])
    end
  end

  describe '#inspector_permit_models' do
    it 'maps Plumbing to plumbing permits' do
      user = create(:user, :plumbing_inspector)
      expect(user.inspector_permit_models).to eq([Plumbing])
    end

    it 'maps Gas to plumbing permits' do
      user = create(:user, :gas_inspector)
      expect(user.inspector_permit_models).to eq([Plumbing])
    end

    it 'maps Electric to electric permits' do
      user = create(:user, :electric_inspector)
      expect(user.inspector_permit_models).to eq([Electric])
    end

    it 'maps Building to building permits' do
      user = create(:user, :building_inspector)
      expect(user.inspector_permit_models).to eq([Building])
    end
  end

  describe '#staff_permit_reviewer?' do
    it 'is true for Plumbing inspectors' do
      expect(create(:user, :plumbing_inspector).staff_permit_reviewer?).to be true
    end

    it 'is false for a regular user' do
      expect(create(:user).staff_permit_reviewer?).to be false
    end
  end

  describe '#inspector?' do
    it 'returns true for Electric role' do
      user = create(:user, roles: ['Electric'])
      expect(user.inspector?).to be true
    end

    it 'returns true for Building role' do
      user = create(:user, roles: ['Building'])
      expect(user.inspector?).to be true
    end

    it 'returns true for Plumbing role' do
      user = create(:user, :plumbing_inspector)
      expect(user.inspector?).to be true
    end

    it 'returns true for Gas role' do
      user = create(:user, :gas_inspector)
      expect(user.inspector?).to be true
    end

    it 'returns false for admin role' do
      user = create(:user, roles: ['admin'])
      expect(user.inspector?).to be false
    end

    it 'returns false for no roles' do
      user = create(:user, roles: [])
      expect(user.inspector?).to be false
    end
  end

  describe 'work hours methods' do
    it 'returns user work_start_hour if set' do
      user = create(:user, work_start_hour: 8)
      expect(user.work_start_hour).to eq(8)
    end

    it 'returns user work_end_hour if set' do
      user = create(:user, work_end_hour: 16)
      expect(user.work_end_hour).to eq(16)
    end

    it 'returns user work_days if set' do
      user = create(:user, work_days: "1,2,3,4,5,6")
      expect(user.work_days).to eq("1,2,3,4,5,6")
    end

    it 'returns user slot_duration_minutes if set' do
      user = create(:user, slot_duration_minutes: 45)
      expect(user.slot_duration_minutes).to eq(45)
    end

    it 'returns work_days_array correctly' do
      user = create(:user, work_days: "1,2,3,4,5")
      expect(user.work_days_array).to eq([1, 2, 3, 4, 5])
    end

    context 'fallback to appsetting defaults' do
      let(:appsetting) { create(:appsetting, work_start_hour: 7, work_end_hour: 19, work_days: "2,4,6", slot_duration_minutes: 90) }

      it 'falls back to appsetting work_start_hour when not set on user' do
        user = create(:user)
        allow(Appsetting).to receive(:first).and_return(appsetting)
        expect(user.work_start_hour).to eq(7)
      end

      it 'falls back to appsetting work_end_hour when not set on user' do
        user = create(:user)
        allow(Appsetting).to receive(:first).and_return(appsetting)
        expect(user.work_end_hour).to eq(19)
      end

      it 'falls back to appsetting work_days when not set on user' do
        user = create(:user)
        allow(Appsetting).to receive(:first).and_return(appsetting)
        expect(user.work_days).to eq("2,4,6")
      end

      it 'falls back to appsetting slot_duration_minutes when not set on user' do
        user = create(:user)
        allow(Appsetting).to receive(:first).and_return(appsetting)
        expect(user.slot_duration_minutes).to eq(90)
      end

      it 'uses hardcoded defaults when no appsetting exists' do
        user = create(:user)
        allow(Appsetting).to receive(:first).and_return(nil)
        expect(user.work_start_hour).to eq(9)
        expect(user.work_end_hour).to eq(17)
        expect(user.work_days).to eq("1,2,3,4,5")
        expect(user.slot_duration_minutes).to eq(30)
      end
    end
  end

  describe 'roles' do
    it 'allows valid roles' do
      user = create(:user, roles: ['admin', 'Manager'])
      expect(user).to be_valid
    end

    it 'rejects invalid roles' do
      user = build(:user, roles: ['invalid_role'])
      expect(user).not_to be_valid
    end
  end
end
