# spec/factories/electric.rb
FactoryBot.define do
  factory :electric do
    sequence(:Permit) { |n| "Z#{format('%08d', n)}" }
    Parcel { "PARCEL123" }
    Entry_Date { Time.current }
    Street_Name { "Main St" }
    Street_Number { "123" }
    Owner { "John Doe" }
    signature { "Signed" }
    sequence(:License_Number) { |n| n }
    License_Class { "Master Electrician" }
    Approval { false }
    status { 0 } # draft
    created_by { "Test User" }
    updated_by { "Test User" }
  end
end