# spec/factories/journeymangasfitter.rb
FactoryBot.define do
  factory :journeymangasfitter do
    sequence(:LicenseNumber) { |n| "JG#{n}" }
    Name { "Test Journeyman Gasfitter" }
    Firm { "Test Gas Firm" }
    Address { "777 Gas Blvd" }
    City { "Gas City" }
    State { "GS" }
    Zip { "77777" }
    LicenseClass { "Journeyman Gasfitter" }
    Email { "jgasfitter@test.com" }
    Phone { "555-7777" }
  end
end
