# spec/models/building_spec.rb
require 'spec_helper'

RSpec.describe Building, type: :model do
  it 'has a valid factory' do
    building = create(:building)
    expect(building).to be_valid
  end

  describe 'validations' do
    it { should validate_presence_of(:Parcel) }
    it { should validate_presence_of(:Permit) }
    it { should validate_presence_of(:Entry_Date) }
    it { should validate_presence_of(:Street_Name) }
    it 'validates that Street_Number cannot be empty on create' do
      building = build(:building, Street_Number: nil)
      building.valid?(:create)
      expect(building.errors[:Street_Number]).to include('is required - please fill in')
    end
    it { should validate_presence_of(:Owner) }
    it { should validate_presence_of(:signature) }
    it 'validates uniqueness of Permit' do
      building = create(:building)
      duplicate_building = build(:building, Permit: building.Permit)
      expect(duplicate_building).not_to be_valid
      expect(duplicate_building.errors[:Permit]).to include('has already been taken')
    end
  end

  describe 'associations' do
    it { should have_one(:parcel) }
    it { should have_one(:constructionsupervisor) }
    it { should have_one(:generalcontractor) }
    it { should have_one(:architect) }
    it { should have_one(:hic) }
    it { should have_one(:engineer_one) }
    it { should have_one(:engineer_two) }
    it { should have_one(:engineer_three) }
    it { should have_one(:engineer_four) }
    it { should have_one(:engineer_five) }
    it { should have_one(:engineer_six) }
    it { should have_many(:inspections) }
    it { should have_many(:attachments) }
    it { should have_many(:documents) }
    it { should have_many(:electric_permits) }
    it { should have_many(:plumbing_permits) }
    it { should have_many(:cofos) }
    it { should have_many(:buildinggroups) }
    it { should accept_nested_attributes_for(:buildinggroups) }
  end

  describe '#approved_or_issued?' do
    context 'when Approval is true' do
      it 'returns true' do
        building = create(:building, Approval: true)
        expect(building.approved_or_issued?).to be true
      end
    end

    context 'when Permit does not start with APP' do
      it 'returns true' do
        building = create(:building, Permit: "BLD123")
        expect(building.approved_or_issued?).to be true
      end
    end

    context 'when Approval is false and Permit starts with APP' do
      it 'returns false' do
        building = create(:building, Approval: false, Permit: "APP999")
        expect(building.approved_or_issued?).to be false
      end
    end
  end

  describe ".search" do
    let(:building1) { create(:building, Entry_Date: Date.current, Street_Name: "Main St") }
    let(:building2) { create(:building, Entry_Date: Date.current, Street_Name: "Oak St") }

    context "with single search parameter" do
      it "finds buildings by permit number" do
        results = Building.search(nil, nil, "HTML", "Permit", building1.Permit, nil, nil, nil, 1, "entry_date ASC", "entry_date ASC")
        expect(results).to include(building1)
        expect(results).not_to include(building2)
      end

      it "finds buildings by street" do
        results = Building.search(nil, nil, "HTML", "Street_Name", "Main", nil, nil, nil, 1, "entry_date ASC", "entry_date ASC")
        expect(results).to include(building1)
        expect(results).not_to include(building2)
      end
    end

    context "with date range" do
      it "filters by date range" do
        from_date = Date.current - 1.day
        to_date = Date.current + 1.day
        results = Building.search(from_date.to_s, to_date.to_s, "HTML", "permit", "APP", nil, nil, nil, 1, "entry_date ASC", "entry_date ASC")
        expect(results).to include(building1, building2)
      end
    end

    context "with multiple search parameters" do
      it "finds buildings matching both criteria" do
        results = Building.search(nil, nil, "HTML", "permit", "APP", "Street_Name", "Main", nil, 1, "entry_date ASC", "entry_date ASC")
        expect(results).to include(building1)
        expect(results).not_to include(building2)
      end
    end

    context "with PDF type" do
      it "returns all results without pagination" do
        results = Building.search(nil, nil, "PDF", "permit", "APP", nil, nil, nil, 1, "entry_date ASC", "entry_date ASC")
        expect(results.to_sql).not_to include("LIMIT")
      end
    end

    context "with invalid search parameters" do
      it "defaults to entry_date for invalid search_by" do
        results = Building.search(nil, nil, "HTML", "invalid_column", "test", nil, nil, nil, 1, "entry_date ASC", "entry_date ASC")
        expect(results).to be_a(ActiveRecord::Relation)
      end
    end
  end
end
