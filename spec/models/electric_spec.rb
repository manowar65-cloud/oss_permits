# spec/models/electric_spec.rb
require 'spec_helper'

RSpec.describe Electric, type: :model do
  it 'has a valid factory' do
    electric = create(:electric)
    expect(electric).to be_valid
  end

  describe 'validations' do
    it { should validate_presence_of(:Parcel) }
    it { should validate_presence_of(:Permit) }
    it { should validate_presence_of(:Entry_Date) }
    it { should validate_presence_of(:Street_Name) }
    it 'validates that Street_Number cannot be empty on create' do
      electric = build(:electric, Street_Number: nil)
      electric.valid?(:create)
      expect(electric.errors[:Street_Number]).to include('is required - please fill in')
    end
    it { should validate_presence_of(:Owner) }
    it { should validate_presence_of(:signature) }
    it 'validates uniqueness of Permit' do
      electric = create(:electric)
      duplicate_electric = build(:electric, Permit: electric.Permit)
      expect(duplicate_electric).not_to be_valid
      expect(duplicate_electric.errors[:Permit]).to include('has already been taken')
    end
  end

  describe 'associations' do
    it { should have_one(:firm) }
    it { should have_one(:licensee) }
    it { should have_many(:inspections) }
    it { should have_many(:attachments) }
    it { should have_many(:documents) }
    it { should have_one(:parcel) }
    it { should have_one(:building) }
  end

  describe '#approved_or_issued?' do
    context 'when Approval is true' do
      it 'returns true' do
        electric = create(:electric, Approval: true)
        expect(electric.approved_or_issued?).to be true
      end
    end

    context 'when Permit does not start with APP' do
      it 'returns true' do
        electric = create(:electric)
        # Ensure the permit doesn't start with APP by using a different prefix
        new_permit = "ELE#{electric.id.to_s.rjust(5, '0')}"
        electric.update(Permit: new_permit)
        expect(electric.approved_or_issued?).to be true
      end
    end

    context 'when Approval is false and Permit starts with APP' do
      it 'returns false' do
        electric = create(:electric, Approval: false, Permit: "APP999")
        expect(electric.approved_or_issued?).to be false
      end
    end
  end

  describe ".search" do
    let(:electric1) { create(:electric, Entry_Date: Date.current, Street_Name: "Main St") }
    let(:electric2) { create(:electric, Entry_Date: Date.current, Street_Name: "Oak St") }

    context "with single search parameter" do
      it "finds electrics by permit number" do
        results = Electric.search(nil, nil, "HTML", "Permit", electric1.Permit, nil, nil, nil, 1, "Entry_Date ASC", "Entry_Date ASC")
        expect(results).to include(electric1)
        expect(results).not_to include(electric2)
      end

      it "finds electrics by street" do
        results = Electric.search(nil, nil, "HTML", "Street_Name", "Main", nil, nil, nil, 1, "Entry_Date ASC", "Entry_Date ASC")
        expect(results).to include(electric1)
        expect(results).not_to include(electric2)
      end
    end

    context "with date range" do
      it "filters by date range" do
        from_date = Date.current - 1.day
        to_date = Date.current + 1.day
        results = Electric.search(from_date.to_s, to_date.to_s, "HTML", "Permit", "APP", nil, nil, nil, 1, "Entry_Date ASC", "Entry_Date ASC")
        expect(results).to include(electric1, electric2)
      end
    end

    context "with multiple search parameters" do
      it "finds electrics matching both criteria" do
        results = Electric.search(nil, nil, "HTML", "Permit", "APP", "Street_Name", "Main", nil, 1, "Entry_Date ASC", "Entry_Date ASC")
        expect(results).to include(electric1)
        expect(results).not_to include(electric2)
      end
    end

    context "with PDF type" do
      it "returns all results without pagination" do
        results = Electric.search(nil, nil, "PDF", "Permit", "ELE", nil, nil, nil, 1, "Entry_Date ASC", "Entry_Date ASC")
        expect(results.to_sql).not_to include("LIMIT")
      end
    end
  end
end
