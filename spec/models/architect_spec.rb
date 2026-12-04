# spec/models/architect_spec.rb
require 'spec_helper'

RSpec.describe Architect, type: :model do
  describe 'validations' do
    it { should validate_uniqueness_of(:LicenseNumber) }
    it { should validate_uniqueness_of(:id) }
  end

  describe 'associations' do
    it { should have_many(:permits) }
  end

  it "has a valid factory" do
    architect = create(:architect)
    expect(architect).to be_valid
  end
end
