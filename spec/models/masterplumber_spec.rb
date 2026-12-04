# spec/models/masterplumber_spec.rb
require 'spec_helper'

RSpec.describe Masterplumber, type: :model do
  describe 'validations' do
    it { should validate_uniqueness_of(:LicenseNumber) }
    it { should validate_uniqueness_of(:id) }
  end

  it "has a valid factory" do
    masterplumber = create(:masterplumber)
    expect(masterplumber).to be_valid
  end
end
