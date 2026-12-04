FactoryBot.define do
  factory :workflow_audit do
    association :record, factory: :building
    from_status { nil }
    to_status { "draft" }
    user { nil }
    reason { "Initial creation" }
    workflow { nil }
    workflow_step { nil }

    trait :status_change do
      from_status { "draft" }
      to_status { "submitted" }
      reason { "Contractor submitted permit" }
    end

    trait :approved do
      from_status { "under_review" }
      to_status { "approved" }
      reason { "Permit meets all requirements" }
    end

    trait :with_user do
      association :user, factory: :user
    end

    trait :with_workflow do
      association :workflow
    end
  end
end
