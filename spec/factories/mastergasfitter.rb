# spec/factories/mastergasfitter.rb
FactoryBot.define do
  factory :mastergasfitter do
    sequence(:LicenseNumber) { |n| "MG#{n}" }
    Name { "Test Master Gasfitter" }
    Firm { "Test Gas Firm" }
    Address { "444 Gas Rd" }
    City { "Gas City" }
    State { "GS" }
    Zip { "44444" }
    LicenseClass { "Master Gasfitter" }
    Email { "gasfitter@test.com" }
    Phone { "555-4444" }
  end
end
