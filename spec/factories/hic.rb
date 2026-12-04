# spec/factories/hic.rb
FactoryBot.define do
  factory :hic do
    sequence(:LicenseNumber) { |n| "HIC#{n}" }
    Name { "Test HIC" }
    Firm { "Test HIC Firm" }
    Address { "789 Main St" }
    City { "HIC City" }
    State { "HC" }
    Zip { "98765" }
    LicenseClass { "HIC" }
    Email { "hic@test.com" }
    Phone { "555-9999" }
  end
end
