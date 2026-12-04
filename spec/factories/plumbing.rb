# spec/factories/plumbing.rb
FactoryBot.define do
  factory :plumbing do
    sequence(:Permit) { |n| "PL#{1000 + n}" }
    Parcel { "PARCEL123" }
    Entry_Date { Time.current }
    Street_Name { "Main St" }
    Street_Number { "123" }
    Owner { "John Doe" }
    signature { "Signed" }
    Fee { 100.0 }
    Approval { false }
    status { 0 } # draft
    Plumber_License_Number { "PLU123" }
    Plumber_License_Type { "Master Plumber" }
    created_by { "Test User" }
    updated_by { "Test User" }

    # Skip permitfixture validation for testing
    skip_permitfixture_validation { true }

    # Alternative approach: build permitfixtures inline
    # permitfixtures_attributes {
    #   [attributes_for(:permitfixture, plumbing: nil)]
    # }
  end
end