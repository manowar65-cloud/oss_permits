# spec/factories/engineer.rb
FactoryBot.define do
  factory :engineer do
    sequence(:LicenseNumber) { |n| "ENG#{n}" }
    Name { "Test Engineer" }
    Firm { "Test Engineering Firm" }
    Address { "456 Oak Ave" }
    City { "Engineer City" }
    State { "ES" }
    Zip { "54321" }
    LicenseClass { "Engineer" }
    Email { "engineer@test.com" }
    Phone { "555-5678" }
  end
end
