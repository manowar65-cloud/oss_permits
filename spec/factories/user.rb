# spec/factories/user.rb
FactoryBot.define do
  factory :user do
    name { "John Doe" }
    sequence(:email) { |n| "user#{n}_#{SecureRandom.hex(4)}@example.com" }
    title { "Permit Clerk" }
    password { "password123" }
    password_confirmation { "password123" }
    roles { ["user"] }

    trait :admin do
      roles { ["admin"] }
      admin { 1 }
    end

    trait :clerk do
      roles { ["Clerk"] }
    end

    trait :manager do
      roles { ["Manager"] }
    end

    trait :electric_inspector do
      roles { ["Electric"] }
      name { "Electric Inspector" }
    end

    trait :building_inspector do
      roles { ["Building"] }
      name { "Building Inspector" }
    end

    trait :plumbing_inspector do
      roles { ["Plumbing"] }
      name { "Plumbing Inspector" }
    end

    trait :gas_inspector do
      roles { ["Gas"] }
      name { "Gas Inspector" }
    end
  end
end