require 'spec_helper'

RSpec.describe LayoutHelper do
  describe '#title' do
    it 'sets show_title instance variable to false when disabled' do
      helper.title('Test Title', false)
      expect(helper.show_title?).to be false
    end

    it 'defaults show_title to true' do
      helper.title('Test Title')
      expect(helper.show_title?).to be true
    end
  end

  describe '#show_title?' do
    it 'returns false when show_title is set to false' do
      helper.title('Test', false)
      expect(helper.show_title?).to be false
    end
  end
end
