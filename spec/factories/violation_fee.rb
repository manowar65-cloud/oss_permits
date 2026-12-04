FactoryBot.define do
  factory :violation_fee do
    issue_name { "Work without permits" }
    first_offense_fee { 250.00 }
    recurrence_fee { 500.00 }
    recurrence { "monthly" }
    max_monthly_fee { 5000.00 }
    is_active { true }
    effective_date { Date.today }
  end
end
