# spec/models/hic_spec.rb
require 'spec_helper'

RSpec.describe Hic, type: :model do
  it "has a valid factory" do
    hic = create(:hic)
    expect(hic).to be_valid
  end
end
