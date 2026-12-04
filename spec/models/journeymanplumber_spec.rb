# spec/models/journeymanplumber_spec.rb
require 'spec_helper'

RSpec.describe Journeymanplumber, type: :model do
  describe 'validations' do
    it { should validate_uniqueness_of(:LicenseNumber) }
  end

  it "has a valid factory" do
    journeymanplumber = create(:journeymanplumber)
    expect(journeymanplumber).to be_valid
  end
end
