# spec/models/constructiontype_spec.rb
require 'spec_helper'

RSpec.describe Constructiontype, type: :model do
  it "has a valid factory" do
    constructiontype = create(:constructiontype)
    expect(constructiontype).to be_valid
  end
end
