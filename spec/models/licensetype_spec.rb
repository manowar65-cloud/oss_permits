# spec/models/licensetype_spec.rb
require 'spec_helper'

RSpec.describe Licensetype, type: :model do
  it "has a valid factory" do
    licensetype = create(:licensetype)
    expect(licensetype).to be_valid
  end
end
