# spec/models/engineer_spec.rb
require 'spec_helper'

RSpec.describe Engineer, type: :model do
  describe 'validations' do
    it { should validate_uniqueness_of(:LicenseNumber) }
    it { should validate_uniqueness_of(:id) }
  end

  describe 'associations' do
    it { should have_many(:engineer_one_permits) }
    it { should have_many(:engineer_two_permits) }
    it { should have_many(:engineer_three_permits) }
    it { should have_many(:engineer_four_permits) }
    it { should have_many(:engineer_five_permits) }
    it { should have_many(:engineer_six_permits) }
  end

  it "has a valid factory" do
    engineer = create(:engineer)
    expect(engineer).to be_valid
  end
end
