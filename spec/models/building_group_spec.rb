require 'rails_helper'

RSpec.describe Buildinggroup, type: :model do
  it "is valid" do
    buildinggroup = create(:buildinggroup)
    expect(buildinggroup).to be_valid
  end

  it "passes validation with a location" do
    buildinggroup = Buildinggroup.new(location: '1st Floor')
    expect(buildinggroup.errors[:location]).to be_empty
  end
end
