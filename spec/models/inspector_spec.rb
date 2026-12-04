# spec/models/inspector_spec.rb
require 'spec_helper'

RSpec.describe Inspector, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:Inspector) }
    it { should validate_presence_of(:Type) }
  end
end
