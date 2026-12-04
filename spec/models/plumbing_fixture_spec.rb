require 'rails_helper'

RSpec.describe Plumbingfixture, type: :model do
  it "is valid" do
    plumbing_fixture = create(:plumbingfixture)
    expect(plumbing_fixture).to be_valid
  end

  it "passes validation with a name" do
    plumbing_fixture = Plumbingfixture.new(Name: "liquid nitrogen")
    expect(plumbing_fixture.errors[:Name]).to be_empty
  end

  it "can be instantiated" do
    plumbing_fixture = Plumbingfixture.new
    expect(plumbing_fixture).to be_an_instance_of(Plumbingfixture)
  end

  it "can be saved successfully" do
    plumbing_fixture = Plumbingfixture.create
    expect(plumbing_fixture).to be_persisted
  end
end
