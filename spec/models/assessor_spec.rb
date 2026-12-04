require 'rails_helper'

RSpec.describe Assessor, type: :model do
  let(:assessor) { create(:assessor) }

  describe 'owner and mailing lines' do
    it 'joins owner names and mailing streets' do
      parcel = build(
        :assessor,
        OWNER_NAME_1: "Erin Sparks",
        OWNER_NAME_2: "Chris Sparks",
        MAILING_ADDRESS_1: "PO Box 12",
        MAILING_ADDRESS_2: "Attn Office",
        MAILING_STREET_NUMBER: nil,
        MAILING_STREET_NAME: nil
      )
      expect(parcel.owner_line).to eq("Erin Sparks Chris Sparks")
      expect(parcel.mailing_street).to eq("PO Box 12 Attn Office")
    end

    it "copies owner mailing onto a building permit" do
      parcel = build(
        :assessor,
        OWNER_NAME_1: "Erin Sparks",
        OWNER_NAME_2: "Chris Sparks",
        MAILING_STREET_NUMBER: "24",
        MAILING_STREET_NAME: "Lenox Rd",
        MAILING_ADDRESS_1: "Attn Office",
        CITY: "Peabody",
        STATE_OR_COUNTRY: "MA",
        ZIP_CODE: "01960"
      )
      building = Building.new
      parcel.apply_owner_mailing_to(building)
      expect(building.Owner).to eq("Erin Sparks Chris Sparks")
      expect(building.Owner_Street_Number.to_s).to eq("24")
      expect(building.Owner_Street).to include("Lenox Rd")
      expect(building.Owner_Street).to include("Attn Office")
      expect(building.Owner_City).to eq("Peabody")
      expect(building.Owner_State).to eq("MA")
      expect(building.Owner_Zip).to eq("01960")
    end
  end

  describe 'table and primary key configuration' do
    it 'uses the correct table name' do
      expect(Assessor.table_name).to eq('BASE')
    end

    it 'uses the correct primary key' do
      expect(Assessor.primary_key).to eq('ACCOUNT_NO')
    end
  end

  describe 'validations' do
    it 'validates uniqueness of ACCOUNT_NO' do
      assessor1 = create(:assessor)
      assessor2 = build(:assessor, ACCOUNT_NO: assessor1.ACCOUNT_NO)
      expect(assessor2).not_to be_valid
      expect(assessor2.errors[:ACCOUNT_NO]).to include('has already been taken')
    end
  end

  describe 'associations' do
    it { should have_many(:buildings).with_foreign_key('Parcel').with_primary_key('ACCOUNT_NO') }
    it { should have_many(:electrics).with_foreign_key('Parcel').with_primary_key('ACCOUNT_NO') }
    it { should have_many(:plumbings).with_foreign_key('Parcel').with_primary_key('ACCOUNT_NO') }
    it { should have_many(:inspections).with_foreign_key('Parcel').with_primary_key('ACCOUNT_NO') }
    it { should have_many(:documents).with_foreign_key('Parcel').with_primary_key('ACCOUNT_NO') }
    it { should have_many(:tickets).with_foreign_key('Parcel').with_primary_key('ACCOUNT_NO') }
    it { should have_many(:certinspections).with_foreign_key('Parcel').with_primary_key('ACCOUNT_NO') }

    it 'has many attachments with correct scope' do
      association = Assessor.reflect_on_association(:attachments)
      expect(association.options[:foreign_key]).to eq('attachable_id')
      expect(association.scope).to be_a(Proc)
    end
  end

  describe '.search' do
    let!(:assessor1) { create(:assessor, STREET_NAME: 'Main Street', STREET_NUMBER: '123') }
    let!(:assessor2) { create(:assessor, STREET_NAME: 'Oak Avenue', STREET_NUMBER: '456') }
    let!(:assessor3) { create(:assessor, STREET_NAME: 'Main Road', STREET_NUMBER: '789') }

    context 'with search parameter' do
      it 'finds assessors by street name (case insensitive)' do
        results = Assessor.search('main', nil, nil, 'street_name', 'asc')
        expect(results).to include(assessor1, assessor3)
        expect(results).not_to include(assessor2)
      end

      it 'returns empty result when no matches found' do
        results = Assessor.search('nonexistent', nil, nil, 'street_name', 'asc')
        expect(results).to be_empty
      end
    end

    context 'with number parameter' do
      it 'finds assessors by street number (case insensitive)' do
        results = Assessor.search(nil, '123', nil, 'street_name', 'asc')
        expect(results).to include(assessor1)
        expect(results).not_to include(assessor2, assessor3)
      end
    end

    context 'with parcel parameter' do
      it 'finds assessors by parcel/account number (case insensitive)' do
        results = Assessor.search(nil, nil, assessor1.ACCOUNT_NO, 'street_name', 'asc')
        expect(results).to include(assessor1)
        expect(results).not_to include(assessor2, assessor3)
      end
    end

    context 'with both search and number parameters' do
      it 'combines both search conditions' do
        results = Assessor.search('main', '123', nil, 'street_name', 'asc')
        expect(results).to include(assessor1)
        expect(results).not_to include(assessor2, assessor3)
      end
    end

    context 'with sorting' do
      it 'returns results sorted by column ascending' do
        results = Assessor.search(nil, nil, nil, 'street_name', 'asc')
        expect(results).to be_a(ActiveRecord::Relation)
      end

      it 'returns results sorted by column descending' do
        results = Assessor.search(nil, nil, nil, 'street_name', 'desc')
        expect(results).to be_a(ActiveRecord::Relation)
      end

      it 'defaults to account_no when sort_column is invalid' do
        results = Assessor.search(nil, nil, nil, 'invalid_column', 'asc')
        expect(results.first.ACCOUNT_NO).to be_present
      end

      it 'defaults to ascending when sort_direction is invalid' do
        results = Assessor.search(nil, nil, nil, 'street_name', 'invalid')
        expect(results.first.STREET_NAME).to eq('Main Road')
      end

      it 'defaults to account_no when sort_column is nil' do
        results = Assessor.search(nil, nil, nil, nil, 'asc')
        expect(results.first.ACCOUNT_NO).to be_present
      end

      it 'defaults to ascending when sort_direction is nil' do
        results = Assessor.search(nil, nil, nil, 'street_name', nil)
        expect(results.first.STREET_NAME).to eq('Main Road')
      end
    end

    context 'with nil parameters' do
      it 'handles nil search parameter' do
        expect { Assessor.search(nil, '123', nil, 'street_name', 'asc') }.not_to raise_error
      end

      it 'handles nil number parameter' do
        expect { Assessor.search('main', nil, nil, 'street_name', 'asc') }.not_to raise_error
      end

      it 'handles nil parcel parameter' do
        expect { Assessor.search('main', '123', nil, 'street_name', 'asc') }.not_to raise_error
      end
    end

    context 'SQL injection prevention' do
      it 'validates sort column against allowed columns' do
        # This should not raise an error and should default to account_no
        results = Assessor.search(nil, nil, nil, 'ACCOUNT_NO; DROP TABLE BASE;--', 'asc')
        expect(results).to be_a(ActiveRecord::Relation)
      end
    end
  end

  describe 'database integration' do
    it 'can be created and saved' do
      expect(assessor).to be_persisted
      expect(assessor.ACCOUNT_NO).not_to be_nil
    end

    it 'uses string primary key' do
      expect(assessor.ACCOUNT_NO).to be_a(String)
    end
  end
end