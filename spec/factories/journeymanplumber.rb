# spec/factories/journeymanplumber.rb
FactoryBot.define do
  factory :journeymanplumber do
    sequence(:LicenseNumber) { |n| "JP#{n}" }
    Name { "Test Journeyman Plumber" }
    Firm { "Test Plumbing Firm" }
    Address { "666 Plumb Ave" }
    City { "Plumb City" }
    State { "PL" }
    Zip { "66666" }
    LicenseClass { "Journeyman Plumber" }
    Email { "jplumber@test.com" }
    Phone { "555-6666" }
  end
end
