# spec/factories/inspector.rb
FactoryBot.define do
  factory :inspector do
    sequence(:ID) { |n| n }
    Inspector { "Test Inspector" }
    Type { "Building" }
  end
end
