# spec/factories/tickets.rb
FactoryBot.define do
  factory :ticket do
    association :parcel, factory: :assessor
    sequence(:Permit) { |n| "TK%04d" % n }
    Inspector { "Alex Rivera" }
    Due_Date { Date.current + 7.days }
    Final_Co { false }
    taken_by { "Test User" }
    Notes { "Test ticket notes" }
    updated_by { "Test User" }
    Issue { "Test issue description" }
    docs_file_name { "test_document.pdf" }
    docs_content_type { "application/pdf" }
    docs_file_siza { 1024 }
    docs_updated_at { Time.current }
    Entry_Date { Date.current }
    Street_Name { "Main Street" }
    Street_Number { 123 }
    Unit { 101 }
    Caller { "John Doe" }
    Department { "Building" }
    Description { "Test ticket description" }
  end
end