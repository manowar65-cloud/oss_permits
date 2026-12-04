FactoryBot.define do
  factory :workflow do
    sequence(:name) { |n| "Test Workflow #{n}" }
    permit_type { "Building" }
    is_active { true }
    configuration { { auto_approval_threshold: 5000, review_deadline_days: 5 }.to_json }

    trait :building do
      name { "Building Permit Workflow" }
      permit_type { "Building" }
    end

    trait :electric do
      name { "Electric Permit Workflow" }
      permit_type { "Electric" }
    end

    trait :plumbing do
      name { "Plumbing Permit Workflow" }
      permit_type { "Plumbing" }
    end

    trait :inactive do
      is_active { false }
    end
  end
end