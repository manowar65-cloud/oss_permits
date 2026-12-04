# spec/factories/certinspections.rb
FactoryBot.define do
  factory :certinspection do
    association :assessor
    sequence(:Permit) { |n| "CERT#{n.to_s.rjust(4, '0')}" }
    Date_Issued { Date.current }
    Street_Name { "Main Street" }
    Street_Number { 123 }
    Owner { "John Doe" }
    Parcel { assessor.ACCOUNT_NO }
    City { "Springfield" }
    State { "MA" }
    Zip { "01101" }
    Description { "Certificate of inspection for residential property" }
    Fee { 100.00 }
    Premises { "Residential Property" }
    Placeofassembly { "Single Family Home" }
    Total_Load { "Normal" }
    Temp_Conditions { "Acceptable" }
  end
end