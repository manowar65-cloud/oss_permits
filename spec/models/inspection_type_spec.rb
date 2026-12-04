# spec/models/inspection_type_spec.rb
require 'spec_helper'

RSpec.describe InspectionType, type: :model do
  it "has a valid factory" do
    inspection_type = create(:inspection_type)
    expect(inspection_type).to be_valid
  end
end
