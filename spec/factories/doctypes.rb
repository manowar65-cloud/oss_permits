# spec/factories/doctypes.rb
FactoryBot.define do
  factory :doctype do
    sequence(:Document) { |n| "Document Type #{n}" }
    Body { "Description and content for document type" }
  end
end