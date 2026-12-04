FactoryBot.define do
  factory :reinspection_fee do
    inspection_type { "Final" }
    permit_type { "Building" }
    tier { 1 }
    fee { 75.00 }
  end
end
