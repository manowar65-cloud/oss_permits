# spec/factories/buildings.rb
FactoryBot.define do
  factory :building do
    sequence(:Permit) { |n| "APP#{1000 + n}" }
    Parcel { "PARCEL123" }
    Entry_Date { Time.current }
    Street_Name { "Main St" }
    Street_Number { "123" }
    Owner { "John Doe" }
    signature { "Signed" }
    Approval { false }
    status { 0 } # draft
    created_by { "Test User" }
    updated_by { "Test User" }
  end
end