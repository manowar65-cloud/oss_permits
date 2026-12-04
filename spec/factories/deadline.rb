FactoryBot.define do
  factory :deadline do
    association :trackable, factory: :building
    deadline_type { "review_deadline" }
    due_at { 5.days.from_now }
    created_by { nil }
    completed { false }
    completed_at { nil }
    notes { nil }

    trait :pending do
      completed { false }
      due_at { 1.day.from_now }
    end

    trait :overdue do
      completed { false }
      due_at { 1.day.ago }
    end

    trait :completed do
      completed { true }
      completed_at { Time.current }
      due_at { 1.day.ago }
    end

    trait :with_user do
      association :created_by, factory: :user
    end

    trait :inspection_deadline do
      deadline_type { "inspection_deadline" }
      due_at { 10.days.from_now }
    end

    trait :approval_deadline do
      deadline_type { "approval_deadline" }
      due_at { 15.days.from_now }
    end
  end
end
