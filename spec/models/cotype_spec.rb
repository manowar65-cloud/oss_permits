# spec/models/cotype_spec.rb
require 'spec_helper'

RSpec.describe Cotype, type: :model do
  it "has a valid factory" do
    cotype = create(:cotype)
    expect(cotype).to be_valid
  end
end
