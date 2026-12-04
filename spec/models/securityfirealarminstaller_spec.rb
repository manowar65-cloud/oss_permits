# spec/models/securityfirealarminstaller_spec.rb
require 'spec_helper'

RSpec.describe Securityfirealarminstaller, type: :model do
  describe 'validations' do
    it { should validate_uniqueness_of(:LicenseNumber) }
    it { should validate_uniqueness_of(:id) }
  end

  it "has a valid factory" do
    installer = create(:securityfirealarminstaller)
    expect(installer).to be_valid
  end
end
