# spec/factories/permit.rb
FactoryBot.define do
  factory :permit do
    association :assessor
    sequence(:Permit) { |n| "APP#{1000 + n}" }
    EntryDate { Time.current }
    Address { "123 Main St" }
    Owner { "John Doe" }
    Status { 0 } # Default to draft status
    approval { false }

    # Allow setting status with symbols (for STI subclasses)
    transient do
      status_symbol { nil }
    end

    trait :draft do
      Status { 0 }
    end

    trait :submitted do
      Status { 1 }
    end

    trait :approved do
      Status { 4 }
      approval { true }
    end
  end
end