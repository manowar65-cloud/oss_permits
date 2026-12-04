FactoryBot.define do
  factory :workflow_step do
    association :workflow
    association :permit_status
    step_order { 1 }
    auto_transition { false }
    transition_delay_hours { nil }
    notification_required { false }
    conditions { {} }

    trait :auto_transition do
      auto_transition { true }
      transition_delay_hours { 24 }
    end

    trait :notification_required do
      notification_required { true }
    end
  end
end