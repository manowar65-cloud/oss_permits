# spec/factories/securityfirealarmbusiness.rb
FactoryBot.define do
  factory :securityfirealarmbusiness do
    sequence(:LicenseNumber) { |n| "SFB#{n}" }
    Name { "Test Fire Alarm Business" }
    Firm { "Test Alarm Business Firm" }
    Address { "999 Business Rd" }
    City { "Business City" }
    State { "BS" }
    Zip { "99999" }
    LicenseClass { "Fire Alarm Business" }
    Email { "firebiz@test.com" }
    Phone { "555-9999" }
  end
end
