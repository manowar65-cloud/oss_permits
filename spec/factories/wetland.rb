# spec/factories/wetland.rb
FactoryBot.define do
  factory :wetland do
    Map_Lot { "100" }
    Street_Number { "123" }
    Street_Name { "Wetland Way" }
  end
end
