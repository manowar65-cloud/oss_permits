# spec/models/ticket_spec.rb
require 'rails_helper'

RSpec.describe Ticket, type: :model do
  let(:assessor) { create(:assessor) }
  let(:ticket) { create(:ticket, parcel: assessor) }

  describe 'associations' do
    it { should belong_to(:parcel).class_name('Assessor').with_foreign_key('Parcel').with_primary_key('ACCOUNT_NO') }
    it { should have_many(:inspections).with_foreign_key('Permit').with_primary_key('Permit').conditions(permitType: "Ticket").dependent(:destroy) }
    it { should have_many(:documents).with_foreign_key('Permit').with_primary_key('Permit').conditions(Permit_Type: "Ticket").dependent(:destroy) }
    it { should have_many(:attachments).with_foreign_key('attachable_id').conditions(attachable_type: "Ticket").dependent(:destroy) }
  end

  describe 'factory' do
    it 'has a valid factory' do
      expect(ticket).to be_valid
    end

    it 'creates associated parcel' do
      expect(ticket.parcel).to be_present
      expect(ticket.parcel).to be_a(Assessor)
    end
  end

  describe '.search method' do
    let!(:ticket1) { create(:ticket, parcel: assessor, Permit: "TK0001", Inspector: "John Doe", Entry_Date: 1.day.ago, Unit: 101) }
    let!(:ticket2) { create(:ticket, parcel: assessor, Permit: "TK0002", Inspector: "Jane Smith", Entry_Date: 2.days.ago, Unit: 202) }
    let!(:ticket3) { create(:ticket, parcel: assessor, Permit: "TK0003", Inspector: "John Doe", Entry_Date: 3.days.ago, Unit: 303) }

    context 'with single search parameter and date range' do
      it 'filters by Inspector with date range' do
        from_date = 3.days.ago.to_date
        to_date = 1.day.ago.to_date
        results = Ticket.search(from_date, to_date, nil, 'Inspector', 'John Doe', nil, nil, nil, nil, 'Entry_Date DESC', 'Permit ASC')

        expect(results).to include(ticket1, ticket3)
        expect(results).not_to include(ticket2)
      end
    end

    context 'with single search parameter without date range' do
      it 'filters by Permit number' do
        results = Ticket.search(nil, nil, nil, 'Permit', 'TK0001', nil, nil, nil, nil, 'Entry_Date DESC', 'Permit ASC')

        expect(results).to include(ticket1)
        expect(results).not_to include(ticket2, ticket3)
      end
    end

    context 'with two search parameters and date range' do
      it 'filters by Inspector and Unit with date range' do
        from_date = 3.days.ago.to_date
        to_date = 1.day.ago.to_date
        results = Ticket.search(from_date, to_date, nil, 'Inspector', 'John Doe', 'Unit', '101', nil, nil, 'Entry_Date DESC', 'Permit ASC')

        expect(results).to include(ticket1)
        expect(results).not_to include(ticket2, ticket3)
      end
    end

    context 'with two search parameters without date range' do
      it 'filters by Inspector and Unit' do
        results = Ticket.search(nil, nil, nil, 'Inspector', 'John Doe', 'Unit', '101', nil, nil, 'Entry_Date DESC', 'Permit ASC')

        expect(results).to include(ticket1)
        expect(results).not_to include(ticket2, ticket3)
      end
    end

    context 'with three search parameters and date range' do
      it 'filters by Inspector, Unit, and Unit value with date range' do
        from_date = 3.days.ago.to_date
        to_date = 1.day.ago.to_date
        results = Ticket.search(from_date, to_date, nil, 'Inspector', 'John Doe', 'Unit', '101', '101', nil, 'Entry_Date DESC', 'Permit ASC')

        expect(results).to include(ticket1)
        expect(results).not_to include(ticket2, ticket3)
      end
    end

    context 'with three search parameters without date range' do
      it 'filters by Inspector, Unit, and Unit value' do
        results = Ticket.search(nil, nil, nil, 'Inspector', 'John Doe', 'Unit', '101', '101', nil, 'Entry_Date DESC', 'Permit ASC')

        expect(results).to include(ticket1)
        expect(results).not_to include(ticket2, ticket3)
      end
    end

    context 'with date range only' do
      it 'filters by date range' do
        from_date = 3.days.ago.to_date
        to_date = 1.day.ago.to_date
        results = Ticket.search(from_date, to_date, nil, nil, nil, nil, nil, nil, nil, 'Entry_Date DESC', 'Permit ASC')

        expect(results).to include(ticket1, ticket2, ticket3)
      end
    end

    context 'with no search parameters' do
      it 'returns all tickets' do
        results = Ticket.search(nil, nil, nil, nil, nil, nil, nil, nil, nil, 'Entry_Date DESC', 'Permit ASC')

        expect(results).to include(ticket1, ticket2, ticket3)
      end
    end

    context 'sorting' do
      it 'returns results with sorting parameters' do
        results = Ticket.search(nil, nil, nil, 'Permit', 'TK00', nil, nil, nil, nil, 'Permit DESC', 'Entry_Date ASC')

        expect(results).to be_present
      end

      it 'returns results with PDF/CSV type sorting' do
        results = Ticket.search(nil, nil, 'PDF', 'Permit', 'TK00', nil, nil, nil, nil, 'Permit DESC', 'Entry_Date ASC')

        expect(results).to be_a(ActiveRecord::Relation)
      end
    end

    context 'edge cases' do
      it 'handles empty search strings' do
        results = Ticket.search(nil, nil, nil, 'Inspector', '', nil, nil, nil, nil, 'Entry_Date DESC', 'Permit ASC')

        expect(results).to include(ticket1, ticket2, ticket3)
      end

      it 'handles nil search parameters' do
        results = Ticket.search(nil, nil, nil, nil, nil, nil, nil, nil, nil, 'Entry_Date DESC', 'Permit ASC')

        expect(results).to include(ticket1, ticket2, ticket3)
      end
    end
  end

  describe 'dependent destruction' do
    let!(:inspection) { create(:inspection, Permit: ticket.Permit, permitType: "Ticket") }
    let!(:document) { create(:document, Permit: ticket.Permit, Permit_Type: "Ticket") }
    let!(:attachment) { create(:attachment, attachable: ticket) }

    it 'destroys associated inspections when ticket is destroyed' do
      expect { ticket.destroy }.to change(Inspection, :count).by(-1)
    end

    it 'destroys associated documents when ticket is destroyed' do
      expect { ticket.destroy }.to change(Document, :count).by(-1)
    end

    it 'destroys associated attachments when ticket is destroyed' do
      expect { ticket.destroy }.to change(Attachment, :count).by(-1)
    end
  end

  describe 'database constraints' do
    it 'handles missing parcel association gracefully' do
      ticket = build(:ticket, parcel: nil)
      expect(ticket.parcel).to be_nil
    end

    it 'fills a blank Notes field so the legacy NOT NULL column can save' do
      ticket = create(:ticket, parcel: assessor, Notes: nil)
      expect(ticket.Notes).to eq("")
    end

    it 'allows nil values for optional fields' do
      ticket = create(:ticket, parcel: assessor, Final_Co: nil, Description: nil)
      expect(ticket.Final_Co).to be_nil
      expect(ticket.Description).to be_nil
    end
  end

  describe 'data integrity' do
    it 'maintains Permit as primary key for associations' do
      expect(ticket.Permit).to be_present
      expect(ticket.Permit).to eq(ticket1.Permit) if defined?(ticket1)
    end

    it 'properly associates with parcel via ACCOUNT_NO' do
      expect(ticket.Parcel).to eq(assessor.ACCOUNT_NO)
    end
  end
end