# spec/factories/permitfixture.rb
FactoryBot.define do
  factory :permitfixture do
    location { "Kitchen" }
    quantity { 1 }
    plumbing

    # Create plumbingfixture first and set the ID
    plumbing_fixture_id do
      plumbingfixture = create(:plumbingfixture)
      plumbingfixture.id
    end

    # Trait for testing without plumbing association
    trait :without_plumbing do
      plumbing { nil }
    end
  end
end