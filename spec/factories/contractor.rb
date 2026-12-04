# spec/factories/contractor.rb
FactoryBot.define do
  factory :contractor do
    sequence(:LicenseNumber) { |n| "AUTO#{10000 + n}" }
    LicenseClass { "A" }
    Firm { "Test Electrical Services" }
    Name { "John Doe" }
    Address { "123 Main St" }
    City { "Test City" }
    State { "MA" }
    Zip { "01960" }
    Phone { "555-123-4567" }
    sequence(:Email) { |n| "contractor#{n}@example.com" }
    Security_License { "SEC123" }
    Online_Access { false }

    trait :online_access do
      Online_Access { true }
      password { "password123" }
      password_confirmation { "password123" }
    end

    trait :journeyman do
      LicenseClass { "Journeyman Electrician" }
    end

    trait :plumber do
      LicenseClass { "Master Plumber" }
    end
  end
end