# spec/models/journeymanelectrician_spec.rb
require 'spec_helper'

RSpec.describe Journeymanelectrician, type: :model do
  describe 'validations' do
    it { should validate_uniqueness_of(:LicenseNumber) }
  end

  it "has a valid factory" do
    journeymanelectrician = create(:journeymanelectrician)
    expect(journeymanelectrician).to be_valid
  end
end
