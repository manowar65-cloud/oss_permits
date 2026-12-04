# spec/models/buildtype_spec.rb
require 'spec_helper'

RSpec.describe Buildtype, type: :model do
  it "has a valid factory" do
    buildtype = create(:buildtype)
    expect(buildtype).to be_valid
  end
end
