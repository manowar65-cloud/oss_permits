# spec/models/usegroup_spec.rb
require 'spec_helper'

RSpec.describe Usegroup, type: :model do
  it "has a valid factory" do
    usegroup = create(:usegroup)
    expect(usegroup).to be_valid
  end
end
