# spec/models/wetland_spec.rb
require 'spec_helper'

RSpec.describe Wetland, type: :model do
  it "has a valid factory" do
    wetland = create(:wetland)
    expect(wetland).to be_valid
  end
end
