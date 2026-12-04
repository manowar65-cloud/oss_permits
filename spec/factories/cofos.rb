# spec/factories/cofos.rb
FactoryBot.define do
  factory :cofo do
    sequence(:CONumber) { |n| "CO#{n}" }
    Permit { "APP123" }
    Parcel { "PARCEL123" }
    Entry_Date { Time.current }
    Type { "Building" }
    Fee { 50.0 }
    Temp { false }
    Final { false }
    Stipulations { "Test stipulations" }
    Date_Expires { Date.new(2025, 9, 9) }
    Payment_Date { Time.current }
    Check_Number { "CHK123" }
  end
end