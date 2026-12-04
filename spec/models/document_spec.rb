require 'rails_helper'

RSpec.describe Document, type: :model do
  let(:document) { create(:document) }
  let(:building) { create(:building) }
  let(:plumbing) { create(:plumbing) }
  let(:electric) { create(:electric) }

  describe 'validations' do
    it { should validate_presence_of(:Entry_Date) }
    it { should validate_presence_of(:Street_Name) }
    it { should validate_presence_of(:Owner) }
    it { should validate_presence_of(:Parcel) }
    it { should validate_presence_of(:DocType) }
    it { should validate_presence_of(:Street_Number) }
    it { should validate_presence_of(:Inspector) }

    context 'with missing required fields' do
      it 'is invalid without Entry_Date' do
        invalid_document = build(:document, Entry_Date: nil)
        expect(invalid_document).not_to be_valid
        expect(invalid_document.errors[:Entry_Date]).to include("can't be blank")
      end

      it 'is invalid without Street' do
        invalid_document = build(:document, Street_Name: nil)
        expect(invalid_document).not_to be_valid
        expect(invalid_document.errors[:Street_Name]).to include("can't be blank")
      end

      it 'is invalid without Owner' do
        invalid_document = build(:document, Owner: nil)
        expect(invalid_document).not_to be_valid
        expect(invalid_document.errors[:Owner]).to include("can't be blank")
      end

      it 'is invalid without Parcel' do
        invalid_document = build(:document, Parcel: nil)
        expect(invalid_document).not_to be_valid
        expect(invalid_document.errors[:Parcel]).to include("can't be blank")
      end

      it 'is invalid without DocType' do
        invalid_document = build(:document, DocType: nil)
        expect(invalid_document).not_to be_valid
        expect(invalid_document.errors[:DocType]).to include("can't be blank")
      end

      it 'is invalid without Street_Number' do
        invalid_document = build(:document, Street_Number: nil)
        expect(invalid_document).not_to be_valid
        expect(invalid_document.errors[:Street_Number]).to include("can't be blank")
      end

      it 'is invalid without Inspector' do
        invalid_document = build(:document, Inspector: nil)
        expect(invalid_document).not_to be_valid
        expect(invalid_document.errors[:Inspector]).to include("can't be blank")
      end
    end
  end

  describe 'associations' do
    it { should belong_to(:building).with_foreign_key('Permit').with_primary_key('Permit').optional }
    it { should belong_to(:plumbing).with_foreign_key('Permit').with_primary_key('Permit').optional }
    it { should belong_to(:electric).with_foreign_key('Permit').with_primary_key('Permit').optional }

    context 'with associated permits' do
      let(:shared_permit) { "T123" }
      let(:building) { create(:building, Permit: shared_permit) }
      let(:plumbing) { create(:plumbing, Permit: shared_permit) }
      let(:electric) { create(:electric, Permit: shared_permit) }
      let(:document_with_building) { create(:document, Permit: shared_permit) }
      let(:document_with_plumbing) { create(:document, Permit: shared_permit) }
      let(:document_with_electric) { create(:document, Permit: shared_permit) }

      it 'belongs to building when permit matches' do
        puts "Building Permit: #{building.Permit}"
        puts "Document Permit: #{document_with_building.Permit}"
        puts "Building exists: #{Building.where(Permit: 'T123').exists?}"
        puts "Document exists: #{Document.where(Permit: 'T123').exists?}"
        expect(document_with_building.building).to eq(building)
      end

      it 'belongs to plumbing when permit matches' do
        puts "Plumbing Permit: #{plumbing.Permit}"
        puts "Document Permit: #{document_with_plumbing.Permit}"
        puts "Plumbing exists: #{Plumbing.where(Permit: 'T123').exists?}"
        puts "Document exists: #{Document.where(Permit: 'T123').exists?}"
        expect(document_with_plumbing.plumbing).to eq(plumbing)
      end

      it 'belongs to electric when permit matches' do
        puts "Electric Permit: #{electric.Permit}"
        puts "Document Permit: #{document_with_electric.Permit}"
        puts "Electric exists: #{Electric.where(Permit: 'T123').exists?}"
        puts "Document exists: #{Document.where(Permit: 'T123').exists?}"
        expect(document_with_electric.electric).to eq(electric)
      end
    end
  end

  describe '.search' do
    let!(:document1) { create(:document, Entry_Date: 10.days.ago, Street_Name: 'Main St', Owner: 'John Doe', Parcel: 'PAR001', Unit: '1A') }
    let!(:document2) { create(:document, Entry_Date: 5.days.ago, Street_Name: 'Oak Ave', Owner: 'Jane Smith', Parcel: 'PAR002', Unit: '2B') }
    let!(:document3) { create(:document, Entry_Date: 1.day.ago, Street_Name: 'Main Rd', Owner: 'Bob Smith', Parcel: 'PAR003', Unit: '3C') }

    context 'with single search parameter and date range' do
      it 'finds documents by search field within date range' do
        from_date = 15.days.ago.to_date
        to_date = 1.day.ago.to_date
        results = Document.search(from_date, to_date, nil, 'Street_Name', 'Main', nil, nil, nil, nil, 'Entry_Date DESC', nil)

        expect(results).to include(document1, document3)
        expect(results).not_to include(document2)
      end
    end

    context 'with single search parameter without date range' do
      it 'finds documents by search field' do
        results = Document.search(nil, nil, nil, 'Owner', 'John', nil, nil, nil, nil, 'Entry_Date DESC', nil)

        expect(results).to include(document1)
        expect(results).not_to include(document2, document3)
      end
    end

    context 'with two search parameters and date range' do
      it 'finds documents by two search fields within date range' do
        from_date = 15.days.ago.to_date
        to_date = 1.day.ago.to_date
        results = Document.search(from_date, to_date, nil, 'Street_Name', 'Main', 'Owner', 'John', nil, nil, 'Entry_Date DESC', nil)

        expect(results).to include(document1)
        expect(results).not_to include(document2, document3)
      end
    end

    context 'with two search parameters without date range' do
      it 'finds documents by two search fields' do
        results = Document.search(nil, nil, nil, 'Street_Name', 'Main', 'Owner', 'John', nil, nil, 'Entry_Date DESC', nil)

        expect(results).to include(document1)
        expect(results).not_to include(document2, document3)
      end
    end

    context 'with three search parameters and date range' do
      it 'finds documents by three search fields within date range' do
        from_date = 15.days.ago.to_date
        to_date = 1.day.ago.to_date
        results = Document.search(from_date, to_date, nil, 'Street_Name', 'Main', 'Owner', 'John', '1A', nil, 'Entry_Date DESC', nil)

        expect(results).to include(document1)
        expect(results).not_to include(document2, document3)
      end
    end

    context 'with three search parameters without date range' do
      it 'finds documents by three search fields' do
        results = Document.search(nil, nil, nil, 'Street_Name', 'Main', 'Owner', 'John', '1A', nil, 'Entry_Date DESC', nil)

        expect(results).to include(document1)
        expect(results).not_to include(document2, document3)
      end
    end

    context 'with date range only' do
      it 'finds documents within date range' do
        from_date = 15.days.ago.to_date
        to_date = 1.day.ago.to_date
        results = Document.search(from_date, to_date, nil, nil, nil, nil, nil, nil, nil, 'Entry_Date DESC', nil)

        expect(results).to include(document1, document2, document3)
      end
    end

    context 'with no parameters' do
      it 'returns all documents' do
        results = Document.search(nil, nil, nil, nil, nil, nil, nil, nil, nil, 'Entry_Date DESC', nil)

        expect(results).to include(document1, document2, document3)
      end
    end

    context 'with PDF/CSV type' do
      it 'orders by sort2 column for PDF type' do
        results = Document.search(nil, nil, 'PDF', nil, nil, nil, nil, nil, nil, 'Entry_Date DESC', 'Owner ASC')

        # Should be ordered by Owner ASC, not Entry_Date DESC
        expect(results.first.Owner).to eq('Bob Smith')
        expect(results.last.Owner).to eq('John Doe')
      end

      it 'orders by sort2 column for CSV type' do
        results = Document.search(nil, nil, 'CSV', nil, nil, nil, nil, nil, nil, 'Entry_Date DESC', 'Owner ASC')

        # Should be ordered by Owner ASC, not Entry_Date DESC
        expect(results.first.Owner).to eq('Bob Smith')
        expect(results.last.Owner).to eq('John Doe')
      end
    end

    context 'with regular type' do
      it 'orders by sort column' do
        results = Document.search(nil, nil, nil, nil, nil, nil, nil, nil, nil, 'Owner ASC', nil)

        expect(results.first.Owner).to eq('Bob Smith')
        expect(results.last.Owner).to eq('John Doe')
      end
    end

    context 'edge cases' do
      it 'handles nil search parameters gracefully' do
        expect { Document.search(nil, nil, nil, 'Street_Name', nil, nil, nil, nil, nil, 'Entry_Date DESC', nil) }.not_to raise_error
      end

      it 'handles empty search parameters gracefully' do
        expect { Document.search(nil, nil, nil, 'Street_Name', '', nil, nil, nil, nil, 'Entry_Date DESC', nil) }.not_to raise_error
      end
    end
  end

  describe 'database integration' do
    it 'can be created and saved' do
      expect(document).to be_persisted
      expect(document.Entry_Date).not_to be_nil
      expect(document.Street_Name).not_to be_nil
      expect(document.Owner).not_to be_nil
    end

    it 'has all required attributes' do
      expect(document.Entry_Date).to be_present
      expect(document.Street_Name).to be_present
      expect(document.Owner).to be_present
      expect(document.Parcel).to be_present
      expect(document.DocType).to be_present
      expect(document.Street_Number).to be_present
      expect(document.Inspector).to be_present
    end
  end
end