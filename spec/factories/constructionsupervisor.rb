# spec/factories/constructionsupervisor.rb
FactoryBot.define do
  factory :constructionsupervisor do
    sequence(:LicenseNumber) { |n| "CS#{n}" }
    Name { "Test Supervisor" }
    Firm { "Test Supervision Firm" }
    Address { "111 Builder Rd" }
    City { "Supervisor City" }
    State { "SV" }
    Zip { "11111" }
    LicenseClass { "Supervisor" }
    Email { "supervisor@test.com" }
    Phone { "555-1111" }
  end
end
