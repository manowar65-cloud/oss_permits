# spec/models/permit_spec.rb
require 'spec_helper'

RSpec.describe Permit, type: :model do
  it 'has a valid factory' do
    permit = create(:permit)
    expect(permit).to be_valid
  end

  describe 'validations' do
    it { should validate_presence_of(:Permit) }
    it { should validate_presence_of(:EntryDate) }
    it { should validate_presence_of(:Address) }
    it { should validate_presence_of(:Owner) }
    it 'validates uniqueness of Permit' do
      existing_permit = create(:permit)
      new_permit = build(:permit, Permit: existing_permit.Permit)
      expect(new_permit).not_to be_valid
      expect(new_permit.errors[:Permit]).to include('has already been taken')
    end
  end

  describe 'associations' do
    it { should have_many(:contractors) }
    it { should have_many(:inspections) }
    it { should belong_to(:assessor) }
    it { should have_many(:electrics) }
    it { should have_many(:buildings) }
    it { should have_many(:plumbings) }
  end

  describe '#approved_or_issued?' do
    context 'when approval is true' do
      it 'returns true' do
        permit = create(:permit, approval: true)
        expect(permit.approved_or_issued?).to be true
      end
    end

    context 'when Permit does not start with APP' do
      it 'returns true' do
        permit = create(:permit, Permit: "BLD123")
        expect(permit.approved_or_issued?).to be true
      end
    end

    context 'when approval is false and Permit starts with APP' do
      it 'returns false' do
        permit = create(:permit, approval: false, Permit: "APP123")
        expect(permit.approved_or_issued?).to be false
      end
    end
  end

  describe '#can_be_edited_by?' do
    let(:user) { create(:user) }

    context 'when permit is approved or issued' do
      it 'returns false' do
        permit = create(:permit, approval: true)
        expect(permit.can_be_edited_by?(user)).to be false
      end

      it 'returns false when permit number does not start with APP' do
        permit = create(:permit, Permit: "BLD123")
        expect(permit.can_be_edited_by?(user)).to be false
      end
    end

    context 'when permit is not approved or issued' do
      it 'returns true' do
        permit = create(:permit, approval: false, Permit: "APP123")
        expect(permit.can_be_edited_by?(create(:user))).to be true
      end
    end

    context 'when permit is approved or issued' do
      it 'returns false' do
        permit = create(:permit, approval: true)
        expect(permit.can_be_edited_by?(create(:user))).to be false
      end
    end
  end

  describe ".search" do
    let!(:permit1) { create(:permit, Permit: "APP123", EntryDate: Date.current, Address: "123 Main St") }
    let!(:permit2) { create(:permit, Permit: "APP456", EntryDate: Date.current, Address: "456 Oak St") }

    context "with single search parameter" do
      it "finds permits by permit number" do
        results = Permit.search("Permit", "APP123", nil, nil, nil, 1, "EntryDate ASC")
        expect(results).to include(permit1)
        expect(results).not_to include(permit2)
      end

      it "finds permits by address" do
        results = Permit.search("Address", "Main", nil, nil, nil, 1, "EntryDate ASC")
        expect(results).to include(permit1)
        expect(results).not_to include(permit2)
      end
    end

    context "with multiple search parameters" do
      it "finds permits matching both criteria" do
        results = Permit.search("Permit", "APP", "Address", "Main", nil, 1, "EntryDate ASC")
        expect(results).to include(permit1)
        expect(results).not_to include(permit2)
      end

      it "finds permits with unit number" do
        permit_with_unit = create(:permit, Permit: "APP789", Unit: "Unit 1")
        results = Permit.search("Permit", "APP", "Address", "Main", "Unit 1", 1, "EntryDate ASC")
        expect(results).to include(permit_with_unit)
        expect(results).not_to include(permit2)
      end
    end

    context "with no search parameters" do
      it "returns all permits" do
        results = Permit.search(nil, nil, nil, nil, nil, 1, "EntryDate ASC")
        expect(results).to include(permit1, permit2)
      end
    end

    context "with sorting" do
      it "orders results by specified column" do
        results = Permit.search(nil, nil, nil, nil, nil, 1, "Permit DESC")
        expect(results.first).to eq(permit2)
        expect(results.last).to eq(permit1)
      end
    end
  end
end