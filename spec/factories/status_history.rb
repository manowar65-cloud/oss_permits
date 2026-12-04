FactoryBot.define do
  factory :status_history do
    association :trackable, factory: :building
    old_status { nil }
    new_status { "draft" }
    changed_by { nil }
    change_reason { "Initial creation" }

    trait :status_change do
      old_status { "draft" }
      new_status { "submitted" }
      change_reason { "Status changed from draft to submitted" }
    end

    trait :with_user do
      association :changed_by, factory: :user
    end
  end
end