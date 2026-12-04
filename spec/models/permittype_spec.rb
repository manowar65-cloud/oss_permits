# spec/models/permittype_spec.rb
require 'spec_helper'

RSpec.describe Permittype, type: :model do
  it "has a valid factory" do
    permittype = create(:permittype)
    expect(permittype).to be_valid
  end
end
