FactoryBot.define do
  factory :permit_status do
    sequence(:name) { |n| "status_#{n}" }
    sequence(:sort_order) { |n| n }
    description { "Test status description" }
    is_active { true }

    trait :draft do
      name { "draft" }
      sort_order { 1 }
      description { "Permit application started but not submitted" }
    end

    trait :submitted do
      name { "submitted" }
      sort_order { 2 }
      description { "Permit application submitted for review" }
    end

    trait :under_review do
      name { "under_review" }
      sort_order { 3 }
      description { "Permit is being reviewed by staff" }
    end

    trait :issued do
      name { "issued" }
      sort_order { 11 }
      description { "Permit has been issued" }
    end
  end
end