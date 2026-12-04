require 'rails_helper'

RSpec.describe Report, type: :model do
  describe '.search' do
    it 'exists as a class method' do
      expect(Report).to respond_to(:search)
    end
  end
end