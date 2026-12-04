require 'rails_helper'

RSpec.describe Plumbingfixture, type: :model do
  describe 'table' do
    it 'has plumbingfixtures table' do
      expect(Plumbingfixture.table_exists?).to be true
    end
  end
end