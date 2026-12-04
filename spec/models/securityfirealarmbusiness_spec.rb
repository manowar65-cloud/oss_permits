# spec/models/securityfirealarmbusiness_spec.rb
require 'spec_helper'

RSpec.describe Securityfirealarmbusiness, type: :model do
  describe 'validations' do
    it { should validate_uniqueness_of(:LicenseNumber) }
    it { should validate_uniqueness_of(:id) }
  end

  it "has a valid factory" do
    business = create(:securityfirealarmbusiness)
    expect(business).to be_valid
  end
end
