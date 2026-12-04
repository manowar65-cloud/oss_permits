# spec/models/mastergasfitter_spec.rb
require 'spec_helper'

RSpec.describe Mastergasfitter, type: :model do
  describe 'validations' do
    it { should validate_uniqueness_of(:LicenseNumber) }
    it { should validate_uniqueness_of(:id) }
  end

  it "has a valid factory" do
    mastergasfitter = create(:mastergasfitter)
    expect(mastergasfitter).to be_valid
  end
end
