# spec/models/masterelectrician_spec.rb
require 'spec_helper'

RSpec.describe Masterelectrician, type: :model do
  describe 'validations' do
    it { should validate_uniqueness_of(:LicenseNumber) }
    it { should validate_uniqueness_of(:id) }
  end

  it "has a valid factory" do
    masterelectrician = create(:masterelectrician)
    expect(masterelectrician).to be_valid
  end
end
