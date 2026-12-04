# spec/models/cofo_spec.rb
require 'spec_helper'

RSpec.describe Cofo, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:Permit) }
    it { should validate_presence_of(:Entry_Date) }
    it { should validate_presence_of(:Type) }
    it { should validate_presence_of(:Fee) }
  end

  describe 'associations' do
    it { should have_many(:payments) }
  end

  it "has a valid factory" do
    cofo = create(:cofo)
    expect(cofo).to be_valid
  end
end
