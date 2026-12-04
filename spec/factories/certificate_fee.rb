FactoryBot.define do
  factory :certificate_fee do
    certificate_type { "Cofo" }
    fee { 150.00 }
    effective_date { Date.today }
  end
end
