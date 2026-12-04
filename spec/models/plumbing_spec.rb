# spec/models/plumbing_spec.rb
require 'spec_helper'

RSpec.describe Plumbing, type: :model do
  it 'has a valid factory' do
    plumbing = create(:plumbing)
    expect(plumbing).to be_valid
  end

  describe 'validations' do
    it { should validate_presence_of(:Parcel) }
    it { should validate_presence_of(:Permit) }
    it { should validate_presence_of(:Entry_Date) }
    it { should validate_presence_of(:Street_Name) }
    it 'validates that Street_Number cannot be empty on create' do
      plumbing = build(:plumbing, Street_Number: nil)
      plumbing.valid?(:create)
      expect(plumbing.errors[:Street_Number]).to include('is required - please fill in')
    end
    it { should validate_presence_of(:signature) }
    it 'validates uniqueness of Permit' do
      plumbing = create(:plumbing)
      duplicate_plumbing = build(:plumbing, Permit: plumbing.Permit)
      expect(duplicate_plumbing).not_to be_valid
      expect(duplicate_plumbing.errors[:Permit]).to include('has already been taken')
    end
    it 'validates Fee is greater than 0 when Approval is true' do
      plumbing = build(:plumbing, Approval: true, Fee: 0)
      expect(plumbing).not_to be_valid
      expect(plumbing.errors[:Fee]).to include("must be greater than 0")
    end

    context 'when Approval is true' do
      it 'validates Fee is greater than 0' do
        plumbing = build(:plumbing, Approval: true, Fee: 0)
        expect(plumbing).not_to be_valid
        expect(plumbing.errors[:Fee]).to include("must be greater than 0")
      end
    end
  end

  describe 'associations' do
    it { should have_many(:inspections) }
    it { should have_many(:attachments) }
    it { should have_many(:documents) }
    it { should have_one(:parcel) }
    it { should have_one(:building) }
    it { should have_one(:plumber) }
    it { should have_many(:permitfixtures) }
    it { should accept_nested_attributes_for(:permitfixtures) }
  end

  describe '#approved_or_issued?' do
    context 'when Approval is true' do
      it 'returns true' do
        plumbing = create(:plumbing, Approval: true)
        expect(plumbing.approved_or_issued?).to be true
      end
    end

    context 'when Permit does not start with APP' do
      it 'returns true' do
        plumbing = create(:plumbing)
        # Ensure the permit doesn't start with APP by using a different prefix
        new_permit = "PLU#{plumbing.id.to_s.rjust(5, '0')}"
        plumbing.update(Permit: new_permit)
        expect(plumbing.approved_or_issued?).to be true
      end
    end

    context 'when Approval is false and Permit starts with APP' do
      it 'returns false' do
        plumbing = create(:plumbing, Approval: false, Permit: "APP999")
        expect(plumbing.approved_or_issued?).to be false
      end
    end
  end

  describe '#all_blank' do
    it 'returns true when all attributes are blank except destroy flag' do
      plumbing = create(:plumbing)
      attributes = { "_destroy" => "1", "id" => "1", "plumbing_id" => "1" }
      expect(plumbing.all_blank(attributes)).to be true
    end

    it 'returns false when any attribute has a value' do
      plumbing = create(:plumbing)
      attributes = { "some_field" => "value" }
      expect(plumbing.all_blank(attributes)).to be false
    end
  end

  describe ".search" do
    let(:plumbing1) { create(:plumbing, Entry_Date: Date.current, Street_Name: "Main St") }
    let(:plumbing2) { create(:plumbing, Entry_Date: Date.current, Street_Name: "Oak St") }

    context "with single search parameter" do
      it "finds plumbings by permit number" do
        results = Plumbing.search(nil, nil, "HTML", "Permit", plumbing1.Permit, nil, nil, nil, 1, "Entry_Date ASC", "Entry_Date ASC")
        expect(results).to include(plumbing1)
        expect(results).not_to include(plumbing2)
      end

      it "finds plumbings by street" do
        results = Plumbing.search(nil, nil, "HTML", "Street_Name", "Main", nil, nil, nil, 1, "Entry_Date ASC", "Entry_Date ASC")
        expect(results).to include(plumbing1)
        expect(results).not_to include(plumbing2)
      end
    end

    context "with date range" do
      it "filters by date range" do
        from_date = Date.current - 1.day
        to_date = Date.current + 1.day
        results = Plumbing.search(from_date.to_s, to_date.to_s, "HTML", "Permit", "PL", nil, nil, nil, 1, "Entry_Date ASC", "Entry_Date ASC")
        expect(results).to include(plumbing1, plumbing2)
      end
    end

    context "with multiple search parameters" do
      it "finds plumbings matching both criteria" do
        results = Plumbing.search(nil, nil, "HTML", "Permit", "PL", "Street_Name", "Main", nil, 1, "Entry_Date ASC", "Entry_Date ASC")
        expect(results).to include(plumbing1)
        expect(results).not_to include(plumbing2)
      end
    end

    context "with PDF type" do
      it "returns all results without pagination" do
        results = Plumbing.search(nil, nil, "PDF", "Permit", "PLU", nil, nil, nil, 1, "Entry_Date ASC", "Entry_Date ASC")
        expect(results.to_sql).not_to include("LIMIT")
      end
    end
  end
end
