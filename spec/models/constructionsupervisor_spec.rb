# spec/models/constructionsupervisor_spec.rb
require 'spec_helper'

RSpec.describe Constructionsupervisor, type: :model do
  describe 'validations' do
    it { should validate_uniqueness_of(:LicenseNumber) }
    it { should validate_uniqueness_of(:id) }
  end

  it "has a valid factory" do
    constructionsupervisor = create(:constructionsupervisor)
    expect(constructionsupervisor).to be_valid
  end
end
