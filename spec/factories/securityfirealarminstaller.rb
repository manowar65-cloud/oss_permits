# spec/factories/securityfirealarminstaller.rb
FactoryBot.define do
  factory :securityfirealarminstaller do
    sequence(:LicenseNumber) { |n| "SFA#{n}" }
    Name { "Test Fire Alarm Installer" }
    Firm { "Test Alarm Firm" }
    Address { "888 Alarm St" }
    City { "Alarm City" }
    State { "AL" }
    Zip { "88888" }
    LicenseClass { "Fire Alarm Installer" }
    Email { "firealarm@test.com" }
    Phone { "555-8888" }
  end
end
