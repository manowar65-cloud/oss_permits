# spec/factories/inspection.rb
FactoryBot.define do
  factory :inspection do
    association :parcel, factory: :assessor
    sequence(:Permit) { |n| "TEST#{1000 + n}" }
    InspectionType { "Rough" }
    Pass { false }
    Fail { false }
    ApptNotes { "Test inspection notes" }
    Inspector { "Test Inspector" }

    ApptStart { DateTime.now }
    ApptEnd { DateTime.now + 1.hour }
    ApptLocation { "Main St" }
    Street_Number { 123 }
    Unit { 1 }
    PermitDescription { "Test permit description" }
    permitType { "Electric" }
    Sequence { 1 }
    latitude { 42.3601 }
    longitude { -71.0589 }
  end
end