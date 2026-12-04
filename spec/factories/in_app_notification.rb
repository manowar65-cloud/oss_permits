FactoryBot.define do
  factory :in_app_notification do
    association :user
    data do
      {
        'type' => 'permit_approved',
        'title' => 'Permit Approved',
        'message' => 'Your permit has been approved!',
        'action_url' => '/permits/1',
        'record_type' => 'Building',
        'record_id' => 1
      }.to_json
    end
    read { false }
    read_at { nil }

    trait :unread do
      read { false }
      read_at { nil }
    end

    trait :read do
      read { true }
      read_at { Time.current }
    end

    trait :permit_submitted do
      data do
        {
          'type' => 'permit_submitted',
          'title' => 'New Permit Submitted',
          'message' => 'A new permit requires review',
          'action_url' => '/permits/1',
          'record_type' => 'Building',
          'record_id' => 1
        }.to_json
      end
    end

    trait :inspection_scheduled do
      data do
        {
          'type' => 'inspection_scheduled',
          'title' => 'Inspection Scheduled',
          'message' => 'An inspection has been scheduled',
          'action_url' => '/inspections/1',
          'record_type' => 'Inspection',
          'record_id' => 1
        }.to_json
      end
    end

    trait :payment_required do
      data do
        {
          'type' => 'payment_required',
          'title' => 'Payment Required',
          'message' => 'Please complete payment for your permit',
          'action_url' => '/permits/1',
          'record_type' => 'Building',
          'record_id' => 1
        }.to_json
      end
    end
  end
end
