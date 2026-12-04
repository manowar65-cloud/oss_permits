# spec/factories/assessor.rb
FactoryBot.define do
  factory :assessor do
    sequence(:ACCOUNT_NO) { |n| "T#{Time.current.to_i % 1000000}#{n}" }
    OWNER_NAME_1 { "John Doe" }
    STREET_NAME { "Main St" }
    STREET_NUMBER { "123" }
    CITY { "Test City" }
    STATE_OR_COUNTRY { "MA" }
    ZIP_CODE { "01960" }
  end
end