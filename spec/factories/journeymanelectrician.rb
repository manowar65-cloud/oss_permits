# spec/factories/journeymanelectrician.rb
FactoryBot.define do
  factory :journeymanelectrician do
    sequence(:LicenseNumber) { |n| "JE#{n}" }
    Name { "Test Journeyman Electrician" }
    Firm { "Test Electric Firm" }
    Address { "555 Electric Way" }
    City { "Electric City" }
    State { "EL" }
    Zip { "55555" }
    LicenseClass { "Journeyman Electrician" }
    Email { "journey@test.com" }
    Phone { "555-5555" }
  end
end
