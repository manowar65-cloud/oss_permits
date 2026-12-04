FactoryBot.define do
  factory :payment do
    association :paymentable, factory: :building
    association :user
    processed_by { nil }
    amount { 100.00 }
    status { :pending }
    payment_method { :credit_card }
    stripe_payment_intent_id { nil }
    stripe_charge_id { nil }
    failure_reason { nil }
    receipt_url { nil }
    notes { nil }
    processed_at { nil }

    trait :completed do
      status { :completed }
      processed_at { Time.current }
    end

    trait :failed do
      status { :failed }
      failure_reason { 'Payment declined' }
      processed_at { Time.current }
    end

    trait :pending do
      status { :pending }
    end

    trait :processing do
      status { :processing }
    end

    trait :refunded do
      status { :refunded }
      processed_at { Time.current }
    end

    trait :online do
      payment_method { :online }
      stripe_payment_intent_id { "pi_#{SecureRandom.alphanumeric(24)}" }
    end

    trait :credit_card do
      payment_method { :credit_card }
    end

    trait :cash do
      payment_method { :cash }
    end

    trait :check do
      payment_method { :check }
    end

    trait :for_building do
      association :paymentable, factory: :building
    end

    trait :for_electric do
      association :paymentable, factory: :electric
    end

    trait :for_plumbing do
      association :paymentable, factory: :plumbing
    end
  end
end
