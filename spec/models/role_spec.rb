# spec/models/role_spec.rb
require 'spec_helper'

RSpec.describe Role, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:name) }
  end

  it "has a valid factory" do
    role = create(:role)
    expect(role).to be_valid
  end
end
