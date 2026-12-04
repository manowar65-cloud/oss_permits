# spec/models/journeymangasfitter_spec.rb
require 'spec_helper'

RSpec.describe Journeymangasfitter, type: :model do
  describe 'validations' do
    it { should validate_uniqueness_of(:LicenseNumber) }
  end

  it "has a valid factory" do
    journeymangasfitter = create(:journeymangasfitter)
    expect(journeymangasfitter).to be_valid
  end
end
