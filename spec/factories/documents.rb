# spec/factories/documents.rb
FactoryBot.define do
  factory :document do
    sequence(:Permit) { |n| "BP#{1000 + n}" }
    Entry_Date { Date.current }
    Street_Name { "Main Street" }
    Owner { "John Doe" }
    Parcel { "123-456-789" }
    DocType { "Building Permit" }
    Street_Number { 123 }
    Inspector { "Alex Rivera" }
    Unit { "1A" }
    Final { 0 }
    Due_Date { Date.current + 7.days }
    Date_of_Notice { Date.current }
    Body { "Document body content" }
    CodeViolation { "No violations" }
    Permit_Type { "Building" }
    Units { 1 }
    Document_Location { "/documents/sample.pdf" }
    Description { "Sample document description" }
    updated_by { "test_user" }
  end
end