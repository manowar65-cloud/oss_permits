require 'rails_helper'

RSpec.describe Buildinggroup, type: :model do
  describe 'associations' do
    it { should belong_to(:building).optional }
  end
end