require 'rails_helper'

RSpec.describe InAppNotification, type: :model do
  let(:user) { create(:user) }

  let(:notification_data) do
    {
      'type' => 'permit_approved',
      'title' => 'Permit Approved',
      'message' => 'Your permit has been approved!',
      'action_url' => '/permits/1',
      'record_type' => 'Building',
      'record_id' => 1
    }.to_json
  end

  describe 'associations' do
    it { should belong_to(:user) }
  end

  describe 'validations' do
    it { should validate_presence_of(:user_id) }
    it { should validate_presence_of(:data) }
  end

  describe 'scopes' do
    let!(:unread_notification) { create(:in_app_notification, user: user, read: false) }
    let!(:read_notification) { create(:in_app_notification, user: user, read: true) }
    let!(:old_notification) { create(:in_app_notification, user: user, created_at: 1.week.ago) }

    describe '.unread' do
      it 'returns unread notifications' do
        expect(InAppNotification.unread).to include(unread_notification)
        expect(InAppNotification.unread).not_to include(read_notification)
      end
    end

    describe '.read' do
      it 'returns read notifications' do
        expect(InAppNotification.read).to include(read_notification)
        expect(InAppNotification.read).not_to include(unread_notification)
      end
    end

    describe '.for_user' do
      let(:other_user) { create(:user) }
      let!(:other_notification) { create(:in_app_notification, user: other_user) }

      it 'returns notifications for specific user' do
        expect(InAppNotification.for_user(user)).to include(unread_notification, read_notification)
        expect(InAppNotification.for_user(user)).not_to include(other_notification)
      end
    end

    describe '.recent' do
      it 'returns limited number of recent notifications' do
        result = InAppNotification.recent
        expect(result.count).to be <= 50
        expect(result).to include(unread_notification)
      end
    end
  end

  describe '#mark_read' do
    let(:notification) { create(:in_app_notification, read: false, read_at: nil) }

    it 'sets read to true and sets read_at' do
      expect {
        notification.mark_read
      }.to change(notification, :read).to(true)
       .and change(notification, :read_at).to be_within(1.second).of(Time.current)
    end
  end

  describe '#mark_unread' do
    let(:notification) { create(:in_app_notification, read: true, read_at: Time.current) }

    it 'sets read to false and clears read_at' do
      expect {
        notification.mark_unread
      }.to change(notification, :read).to(false)
       .and change(notification, :read_at).to be_nil
    end
  end

  describe '.mark_all_read_for' do
    let!(:notification1) { create(:in_app_notification, user: user, read: false) }
    let!(:notification2) { create(:in_app_notification, user: user, read: false) }

    it 'marks all unread notifications as read for user' do
      InAppNotification.mark_all_read_for(user)
      expect(notification1.reload.read).to be true
      expect(notification2.reload.read).to be true
    end
  end

  describe 'data accessors' do
    let(:notification) { create(:in_app_notification, user: user, data: notification_data) }

    describe '#notification_type' do
      it 'returns type from data' do
        expect(notification.notification_type).to eq('permit_approved')
      end
    end

    describe '#notification_title' do
      it 'returns title from data' do
        expect(notification.notification_title).to eq('Permit Approved')
      end
    end

    describe '#notification_message' do
      it 'returns message from data' do
        expect(notification.notification_message).to eq('Your permit has been approved!')
      end
    end

    describe '#action_url' do
      it 'returns action_url from data' do
        expect(notification.action_url).to eq('/permits/1')
      end
    end

    describe '#record_type' do
      it 'returns record_type from data' do
        expect(notification.record_type).to eq('Building')
      end
    end

    describe '#record_id' do
      it 'returns record_id from data' do
        expect(notification.record_id).to eq(1)
      end
    end
  end

  describe '#formatted_notification' do
    let(:notification) { create(:in_app_notification, user: user, data: notification_data) }

    it 'returns hash with notification details' do
      formatted = notification.formatted_notification
      expect(formatted[:type]).to eq('permit_approved')
      expect(formatted[:title]).to eq('Permit Approved')
      expect(formatted[:message]).to eq('Your permit has been approved!')
      expect(formatted[:url]).to eq('/permits/1')
      expect(formatted[:time]).to be_present
    end
  end
end
