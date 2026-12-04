# spec/factories/masterelectrician.rb
FactoryBot.define do
  factory :masterelectrician do
    sequence(:LicenseNumber) { |n| "ME#{n}" }
    Name { "Test Master Electrician" }
    Firm { "Test Electric Firm" }
    Address { "222 Electric Ave" }
    City { "Electric City" }
    State { "EL" }
    Zip { "22222" }
    LicenseClass { "Master Electrician" }
    Email { "master@test.com" }
    Phone { "555-2222" }
  end
end
