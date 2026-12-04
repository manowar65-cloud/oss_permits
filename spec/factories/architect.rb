# spec/factories/architect.rb
FactoryBot.define do
  factory :architect do
    sequence(:LicenseNumber) { |n| "ARCH#{n}" }
    Name { "Test Architect" }
    Firm { "Test Architecture Firm" }
    Address { "123 Main St" }
    City { "Test City" }
    State { "TS" }
    Zip { "12345" }
    LicenseClass { "Architect" }
    Email { "architect@test.com" }
    Phone { "555-1234" }
  end
end
