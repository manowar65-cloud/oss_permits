# spec/factories/masterplumber.rb
FactoryBot.define do
  factory :masterplumber do
    sequence(:LicenseNumber) { |n| "MP#{n}" }
    Name { "Test Master Plumber" }
    Firm { "Test Plumbing Firm" }
    Address { "333 Plumb St" }
    City { "Plumb City" }
    State { "PL" }
    Zip { "33333" }
    LicenseClass { "Master Plumber" }
    Email { "plumber@test.com" }
    Phone { "555-3333" }
  end
end
