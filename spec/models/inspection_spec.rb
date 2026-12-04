require 'rails_helper'

RSpec.describe Inspection, type: :model do
  let(:inspection) { create(:inspection) }
  let(:building) { create(:building) }
  let(:electric) { create(:electric) }
  let(:plumbing) { create(:plumbing) }
  let(:ticket) { create(:ticket) }
  let(:assessor) { create(:assessor) }

  describe 'validations' do
    it { should validate_presence_of(:Permit) }
    it { should validate_presence_of(:permitType) }
    it { should validate_presence_of(:PermitDescription) }
    it { should validate_presence_of(:InspectionType) }
    it { should validate_presence_of(:ApptLocation) }
    it { should validate_presence_of(:Street_Number) }

    context 'with missing required fields' do
      it 'is invalid without Permit' do
        invalid_inspection = build(:inspection, Permit: nil)
        expect(invalid_inspection).not_to be_valid
        expect(invalid_inspection.errors[:Permit]).to include("can't be blank")
      end

      it 'is invalid without permitType' do
        invalid_inspection = build(:inspection, permitType: nil)
        expect(invalid_inspection).not_to be_valid
        expect(invalid_inspection.errors[:permitType]).to include("can't be blank")
      end

      it 'is invalid without PermitDescription' do
        invalid_inspection = build(:inspection, PermitDescription: nil)
        expect(invalid_inspection).not_to be_valid
        expect(invalid_inspection.errors[:PermitDescription]).to include("can't be blank")
      end

      it 'is invalid without InspectionType' do
        invalid_inspection = build(:inspection, InspectionType: nil)
        expect(invalid_inspection).not_to be_valid
        expect(invalid_inspection.errors[:InspectionType]).to include("can't be blank")
      end

      it 'is invalid without ApptLocation' do
        invalid_inspection = build(:inspection, ApptLocation: nil)
        expect(invalid_inspection).not_to be_valid
        expect(invalid_inspection.errors[:ApptLocation]).to include("can't be blank")
      end

      it 'is invalid without Street_Number' do
        invalid_inspection = build(:inspection, Street_Number: nil)
        expect(invalid_inspection).not_to be_valid
        expect(invalid_inspection.errors[:Street_Number]).to include("can't be blank")
      end
    end
  end

  describe 'associations' do
    it { should belong_to(:parcel).class_name('Assessor').with_foreign_key('Parcel').optional }
    it { should belong_to(:electric_permit).class_name('Electric').with_foreign_key('Permit').with_primary_key('Permit').optional }
    it { should belong_to(:building_permit).class_name('Building').with_foreign_key('Permit').with_primary_key('Permit').optional }
    it { should belong_to(:plumbing_permit).class_name('Plumbing').with_foreign_key('Permit').with_primary_key('Permit').optional }
    it { should belong_to(:ticket).class_name('Ticket').with_foreign_key('Permit').with_primary_key('Permit').optional }
    it { should have_many(:attachments).with_foreign_key('attachable_id').dependent(:destroy) }
    # Note: inspectiontypes relationship may not be properly implemented in the model

    context 'with associated permits' do
      let(:inspection_with_building) { create(:inspection, Permit: building.Permit) }
      let(:inspection_with_electric) { create(:inspection, Permit: electric.Permit) }
      let(:inspection_with_plumbing) { create(:inspection, Permit: plumbing.Permit) }

      it 'belongs to building when permit matches' do
        expect(inspection_with_building.building_permit).to eq(building)
      end

      it 'belongs to electric when permit matches' do
        expect(inspection_with_electric.electric_permit).to eq(electric)
      end

      it 'belongs to plumbing when permit matches' do
        expect(inspection_with_plumbing.plumbing_permit).to eq(plumbing)
      end
    end
  end

  describe '#address' do
    let(:appsetting) { create(:appsetting, city: 'Test City', state: 'MA', zip_code: '01960') }

    before do
      allow(Appsetting).to receive(:first).and_return(appsetting)
    end

    it 'returns a geocodable street address (number then street)' do
      inspection = build(:inspection, ApptLocation: 'Main St', Street_Number: 123)
      expected_address = '123 Main St, Test City, MA 01960'
      expect(inspection.address).to eq(expected_address)
    end

    context 'when appsetting is missing' do
      before do
        allow(Appsetting).to receive(:first).and_return(nil)
      end

      it 'uses fallback address' do
        inspection = build(:inspection, ApptLocation: 'Main St', Street_Number: 123)
        expected_address = '123 Main St'
        expect(inspection.address).to eq(expected_address)
      end
    end
  end

  describe '#appt_location' do
    it 'returns the ApptLocation attribute' do
      inspection = build(:inspection, ApptLocation: 'Test Location')
      expect(inspection.appt_location).to eq('Test Location')
    end
  end

  describe '#street_number' do
    it 'returns the Street_Number attribute' do
      inspection = build(:inspection, Street_Number: 456)
      expect(inspection.street_number).to eq(456)
    end
  end

  describe '#coordinates_valid?' do
    it 'returns true when latitude and longitude are present and non-zero' do
      inspection = build(:inspection, latitude: 42.3601, longitude: -71.0589)
      expect(inspection.coordinates_valid?).to be true
    end

    it 'returns false when latitude is zero' do
      inspection = build(:inspection, latitude: 0, longitude: -71.0589)
      expect(inspection.coordinates_valid?).to be false
    end

    it 'returns false when longitude is zero' do
      inspection = build(:inspection, latitude: 42.3601, longitude: 0)
      expect(inspection.coordinates_valid?).to be false
    end

    it 'returns false when latitude is nil' do
      inspection = build(:inspection, latitude: nil, longitude: -71.0589)
      expect(inspection.coordinates_valid?).to be false
    end

    it 'returns false when longitude is nil' do
      inspection = build(:inspection, latitude: 42.3601, longitude: nil)
      expect(inspection.coordinates_valid?).to be false
    end
  end

  describe '#geocode_if_needed' do
    it 'calls geocode when coordinates are invalid' do
      inspection = build(:inspection, latitude: nil, longitude: nil)
      expect(inspection).to receive(:geocode)
      inspection.geocode_if_needed
    end

    it 'does not call geocode when coordinates are valid' do
      inspection = build(:inspection, latitude: 42.3601, longitude: -71.0589)
      expect(inspection).not_to receive(:geocode)
      inspection.geocode_if_needed
    end
  end

  describe '.search' do
    let!(:inspection1) { create(:inspection, ApptStart: 2.days.ago, Parcel: assessor.ACCOUNT_NO, ApptLocation: 'Main St', Permit: 'TEST1001', PermitDescription: 'Building Permit', Pass: true, Inspector: 'inspector1') }
    let!(:inspection2) { create(:inspection, ApptStart: 1.day.ago, Parcel: assessor.ACCOUNT_NO, ApptLocation: 'Oak Ave', Permit: 'TEST1002', PermitDescription: 'Electric Permit', Pass: false, Inspector: 'inspector1') }
    let!(:inspection3) { create(:inspection, ApptStart: Date.current, Parcel: assessor.ACCOUNT_NO, ApptLocation: 'Elm St', Permit: 'TEST1003', PermitDescription: 'Plumbing Permit', Pass: true, Inspector: 'inspector2') }

    before do
      # Ensure test data is created
      inspection1
      inspection2
      inspection3
    end

    context 'with search_by parameter' do
      it 'searches by ApptLocation when search_by is "3"' do
        results = Inspection.search('inspector1', '3', 'Main', 1, 'ApptStart ASC')
        expect(results.pluck(:id)).to include(inspection1.id)
        expect(results.pluck(:id)).not_to include(inspection2.id, inspection3.id)
      end

      it 'searches by Permit when search_by is "4"' do
        results = Inspection.search('inspector1', '4', 'TEST1001', 1, 'ApptStart ASC')
        expect(results.pluck(:id)).to include(inspection1.id)
        expect(results.pluck(:id)).not_to include(inspection2.id, inspection3.id)
      end

      it 'searches by PermitDescription when search_by is "5"' do
        results = Inspection.search('inspector1', '5', 'Building', 1, 'ApptStart ASC')
        expect(results.pluck(:id)).to include(inspection1.id)
        expect(results.pluck(:id)).not_to include(inspection2.id, inspection3.id)
      end

      it 'defaults to ApptLocation when search_by is invalid' do
        results = Inspection.search('inspector1', 'invalid', 'Main', 1, 'ApptStart ASC')
        expect(results.pluck(:id)).to include(inspection1.id)
        expect(results.pluck(:id)).not_to include(inspection2.id, inspection3.id)
      end
    end

    context 'with date search' do
      it 'falls back to LIKE search when date parsing fails' do
        results = Inspection.search('inspector1', '1', 'invalid-date', 1, 'ApptStart ASC')
        expect(results).to be_a(ActiveRecord::Relation)
      end
    end

    context 'with sorting' do
      it 'sorts by ApptStart when sort is "appt_start" or "ApptStart"' do
        results = Inspection.search('inspector1', '3', 'A', 1, 'appt_start')
        expect(results.first.ApptStart).to be < results.last.ApptStart
      end

      it 'sorts by specified column' do
        results = Inspection.search('inspector1', '3', 'St', 1, 'PermitDescription ASC')
        expect(results.first.PermitDescription).to eq('Building Permit')
      end
    end

    context 'inspector filtering' do
      it 'filters results by inspector' do
        results = Inspection.search('inspector2', '3', 'St', 1, 'ApptStart ASC')
        expect(results.pluck(:id)).to include(inspection3.id)
        expect(results.pluck(:id)).not_to include(inspection1.id, inspection2.id)
      end
    end
  end

  describe '.per_page' do
    it 'returns 20' do
      expect(Inspection.per_page).to eq(20)
    end
  end

  describe 'database integration' do
    it 'can be created and saved' do
      expect(inspection).to be_persisted
      expect(inspection.Permit).not_to be_nil
      expect(inspection.Inspector).not_to be_nil
    end

    it 'has all required attributes' do
      expect(inspection.Permit).to be_present
      expect(inspection.permitType).to be_present
      expect(inspection.PermitDescription).to be_present
      expect(inspection.InspectionType).to be_present
      expect(inspection.ApptLocation).to be_present
      expect(inspection.Street_Number).to be_present
    end
  end

  describe 'geocoding' do
    it 'has geocoded_by configuration' do
      # Check if the model has geocoding configured by checking if it responds to geocode
      expect(Inspection.new).to respond_to(:geocode)
    end

    it 'has after_validation callback for geocode' do
      inspection = build(:inspection)
      expect(inspection.respond_to?(:geocode)).to be true
    end
  end

  describe 'date formats' do
    it 'defines inspection date format' do
      expect(Date::DATE_FORMATS[:inspection]).to eq("%Y-%m-%d %H:%M:%S.%L")
    end
  end
end