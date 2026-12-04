# spec/factories/licenseclass.rb
FactoryBot.define do
  factory :licenseclass do
    sequence(:Name) { |n| "License Class #{n}" }
    sequence(:code) { |n| "Z#{n}" }
    trade { "Electric" }
    state { "MA" }
    slot { "both" }
    description { "License class" }
  end
end