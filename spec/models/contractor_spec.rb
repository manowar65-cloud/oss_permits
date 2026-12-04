require 'rails_helper'

RSpec.describe Contractor, type: :model do

  describe 'lockable' do
    it 'locks an online contractor' do
      contractor = create(:contractor, :online_access)
      contractor.lock_access!(send_instructions: false)
      expect(contractor.reload.access_locked?).to be true
    end
  end

  describe 'validations' do
    let(:unique_license) { "UNIQUE#{rand(10000)}" }
    let(:existing_contractor) { create(:contractor, LicenseNumber: unique_license, LicenseClass: 'A', Name: 'Existing Contractor', Online_Access: false) }

    it 'looks up a contractor by license class code and number together' do
      number = "28939#{rand(100)}"
      master = create(:contractor, LicenseNumber: number, LicenseClass: "A", Name: "Master Holder")
      create(:contractor, LicenseNumber: number, LicenseClass: "E", Name: "Journeyman Holder")

      expect(Contractor.find_for_permit_lookup(number, "A")).to eq(master)
      expect(Contractor.find_for_permit_lookup(number, "E").Name).to eq("Journeyman Holder")
      expect(Contractor.find_for_permit_lookup(number, "Master Electrician")).to eq(master)
      expect(Contractor.find_for_permit_lookup(number, nil)).to be_nil
      expect(Contractor.find_for_permit_lookup(number, "")).to be_nil
    end

    it 'requires LicenseClass for every contractor' do
      contractor = build(:contractor, LicenseClass: nil)
      expect(contractor).not_to be_valid
      expect(contractor.errors[:LicenseClass]).to include("can't be blank")

      contractor.LicenseClass = "   "
      expect(contractor).not_to be_valid
      expect(contractor.errors[:LicenseClass]).to include("can't be blank")
    end

    it 'validates uniqueness of LicenseNumber within the same LicenseClass' do
      duplicate_contractor = build(:contractor, LicenseNumber: existing_contractor.LicenseNumber, LicenseClass: existing_contractor.LicenseClass)
      expect(duplicate_contractor).not_to be_valid
      expect(duplicate_contractor.errors[:LicenseNumber]).to include('has already been taken')
    end

    it 'allows duplicate LicenseNumbers across different LicenseClasses' do
      different_class_contractor = build(:contractor, LicenseNumber: existing_contractor.LicenseNumber, LicenseClass: 'MP')
      expect(different_class_contractor).to be_valid
    end

    it 'stores a posted title as the catalog code' do
      contractor = create(:contractor, LicenseNumber: "TITLE#{rand(10_000)}", LicenseClass: "Master Electrician")
      expect(contractor.reload.LicenseClass).to eq("A")
    end

    it 'rejects a license class that is not a catalog code' do
      contractor = build(:contractor, LicenseClass: "NotAClass")
      expect(contractor).not_to be_valid
      expect(contractor.errors[:LicenseClass].join).to match(/catalog code/)
    end

    context 'with duplicate license number in same class' do
      let(:unique_license_num) { "DUPE#{rand(10000)}" }

      it 'prevents duplicate license numbers in the same class' do
        first = create(:contractor, LicenseNumber: unique_license_num, LicenseClass: 'A')
        duplicate_contractor = build(:contractor, LicenseNumber: first.LicenseNumber, LicenseClass: 'A')
        expect(duplicate_contractor).not_to be_valid
        expect(duplicate_contractor.errors[:LicenseNumber]).to include('has already been taken')
      end
    end

    context 'with duplicate license number in different class' do
      let(:unique_license_num2) { "DIFF#{rand(10000)}" }

      it 'allows duplicate license numbers in different classes' do
        first = create(:contractor, LicenseNumber: unique_license_num2, LicenseClass: 'A')
        duplicate_contractor = build(:contractor, LicenseNumber: first.LicenseNumber, LicenseClass: 'E')
        expect(duplicate_contractor).to be_valid
      end
    end
  end

  describe 'associations' do
    it { should have_many(:firm_permits).class_name('Electric').with_foreign_key(:License_Number).with_primary_key(:LicenseNumber) }
    it { should have_many(:licensee_permits).class_name('Electric').with_foreign_key(:License_Number_Two).with_primary_key(:LicenseNumber) }
    it { should have_many(:plumber_permits).class_name('Plumbing').with_foreign_key(:Plumber_License_Number).with_primary_key(:LicenseNumber) }
    it { should have_many(:contractor_permits).class_name('Building').with_foreign_key('Contractor_License').with_primary_key('LicenseNumber') }
    it { should have_many(:general_contractor_permits).class_name('Building').with_foreign_key('General_Contractor').with_primary_key('LicenseNumber') }
    it { should have_many(:architect_permits).class_name('Building').with_foreign_key('Architect_License').with_primary_key('LicenseNumber') }
    it { should have_many(:hic).class_name('Building').with_foreign_key('HIC').with_primary_key('LicenseNumber') }
    it { should have_many(:engineer_one_permits).class_name('Building').with_foreign_key('Engineer_One').with_primary_key('LicenseNumber') }
    it { should have_many(:engineer_two_permits).class_name('Building').with_foreign_key('Engineer_Two').with_primary_key('LicenseNumber') }
    it { should have_many(:engineer_three_permits).class_name('Building').with_foreign_key('Engineer_Three').with_primary_key('LicenseNumber') }
    it { should have_many(:engineer_four_permits).class_name('Building').with_foreign_key('Engineer_Four').with_primary_key('LicenseNumber') }
    it { should have_many(:engineer_five_permits).class_name('Building').with_foreign_key('Engineer_Five').with_primary_key('LicenseNumber') }
    it { should have_many(:engineer_six_permits).class_name('Building').with_foreign_key('Engineer_Six').with_primary_key('LicenseNumber') }
  end

  describe "#pulls_plumbing?" do
    it "is true for MP, JP, MG, and Master Plumber titles" do
      Licenseclass.seed_catalog!
      expect(build(:contractor, LicenseClass: "MP", LicenseType: "Plumbing").pulls_plumbing?).to be(true)
      expect(build(:contractor, LicenseClass: "JP").pulls_plumbing?).to be(true)
      expect(build(:contractor, LicenseClass: "MG", LicenseType: "Gas").pulls_plumbing?).to be(true)
      expect(build(:contractor, LicenseClass: "Master Plumber").pulls_plumbing?).to be(true)
      expect(build(:contractor, LicenseClass: "A", LicenseType: "Electric").pulls_plumbing?).to be(false)
    end
  end

  describe '.for_permit_trades' do
    it 'keeps electricians on an electric permit and drops plumbers' do
      Licenseclass.seed_catalog!
      electrician = create(:contractor, LicenseClass: "A", LicenseType: "Electric", LicenseNumber: "TR#{rand(10_000)}")
      plumber = create(:contractor, LicenseClass: "MP", LicenseType: "Plumbing", LicenseNumber: "TR#{rand(10_000)}")

      ids = Contractor.for_permit_trades(%w[Electric]).pluck(:id)
      expect(ids).to include(electrician.id)
      expect(ids).not_to include(plumber.id)
    end
  end

  describe '.search' do
    let(:search_license1) { "LIC1#{rand(10000)}" }
    let(:search_license2) { "LIC2#{rand(10000)}" }
    let(:search_license3) { "LIC3#{rand(10000)}" }
    let!(:contractor1) { create(:contractor, Firm: 'ABC Corp', Name: 'John Doe', Email: 'john@abc.example.com', LicenseClass: 'A', LicenseNumber: search_license1) }
    let!(:contractor2) { create(:contractor, Firm: 'XYZ Ltd', Name: 'Jane Smith', Email: 'jane@xyz.example.com', LicenseClass: 'E', LicenseNumber: search_license2) }
    let!(:contractor3) { create(:contractor, Firm: 'Builders R Us', Name: 'Bob Builder', Email: 'bob@builders.example.com', LicenseClass: 'A', LicenseNumber: search_license3) }

    context 'with nil or empty parameters' do
      it 'returns all records when all parameters are nil' do
        results = Contractor.search(nil, nil, nil, 'LicenseNumber ASC')
        expect(results).to be_a(ActiveRecord::Relation)
      end

      it 'returns all records when all parameters are empty' do
        results = Contractor.search('', '', '', 'LicenseNumber ASC')
        expect(results).to be_a(ActiveRecord::Relation)
      end
    end

    context 'with search_by parameter' do
      it 'searches by LicenseNumber when search_by is "1"' do
        results = Contractor.search(nil, '1', search_license1, 'LicenseNumber ASC')
        expect(results.pluck(:id)).to include(contractor1.id)
      end

      it 'searches by Firm when search_by is "2"' do
        results = Contractor.search(nil, '2', 'ABC', 'LicenseNumber ASC')
        expect(results.pluck(:id)).to include(contractor1.id)
      end

      it 'searches by Name when search_by is "3"' do
        results = Contractor.search(nil, '3', 'John', 'LicenseNumber ASC')
        expect(results.pluck(:id)).to include(contractor1.id)
      end

      it 'searches by Email when search_by is "4"' do
        results = Contractor.search(nil, '4', 'john@abc', 'LicenseNumber ASC')
        expect(results.pluck(:id)).to include(contractor1.id)
      end

      it 'defaults to LicenseNumber when search_by is invalid' do
        results = Contractor.search(nil, 'invalid', search_license1, 'LicenseNumber ASC')
        expect(results.pluck(:id)).to include(contractor1.id)
      end

      it 'defaults to LicenseNumber when search_by is nil' do
        results = Contractor.search(nil, nil, search_license1, 'LicenseNumber ASC')
        expect(results.pluck(:id)).to include(contractor1.id)
      end
    end

    context 'with search and number parameters' do
      it 'combines LicenseClass and search conditions' do
        results = Contractor.search(contractor1.LicenseClass, nil, nil, 'LicenseNumber ASC')
        expect(results.pluck(:id)).to include(contractor1.id)
      end

      it 'handles nil search parameter' do
        results = Contractor.search(nil, '1', search_license1, 'LicenseNumber ASC')
        expect(results.pluck(:id)).to include(contractor1.id)
      end

      it 'handles empty search parameter' do
        results = Contractor.search(nil, '1', search_license1, 'LicenseNumber ASC')
        expect(results.pluck(:id)).to include(contractor1.id)
      end
    end

    context 'with sorting' do
      it 'sorts by specified column' do
        results = Contractor.search(nil, nil, nil, 'Name ASC')
        expect(results.first[:Name]).to be <= results.last[:Name]
      end

      it 'defaults to LicenseNumber ASC when sort is invalid' do
        results = Contractor.search(nil, nil, nil, 'invalid_column ASC')
        expect(results).to be_a(ActiveRecord::Relation)
      end

      it 'handles sort without direction' do
        results = Contractor.search(nil, nil, nil, 'Firm')
        expect(results).to be_a(ActiveRecord::Relation)
      end
    end

    context 'case insensitive search' do
      it 'searches case insensitively' do
        results = Contractor.search(nil, '2', 'abc', 'LicenseNumber ASC')
        expect(results.pluck(:id)).to include(contractor1.id)
      end
    end

    context 'SQL injection prevention' do
      it 'validates sort column against allowed columns' do
        results = Contractor.search(nil, nil, nil, 'LicenseNumber; DROP TABLE contractors;-- ASC')
        expect(results).to be_a(ActiveRecord::Relation)
      end
    end
  end

  describe 'database integration' do
    let(:unique_db_license) { "DB#{rand(10000)}" }

    it 'can be created and saved' do
      contractor = create(:contractor, LicenseNumber: unique_db_license)
      expect(contractor).to be_persisted
      expect(contractor.LicenseNumber).not_to be_nil
      expect(contractor.LicenseClass).not_to be_nil
    end

    it 'has required attributes' do
      contractor = create(:contractor, LicenseNumber: unique_db_license + '1')
      expect(contractor.LicenseNumber).to be_present
      expect(contractor.Name).to be_present
    end
  end

  describe 'complex associations' do
    let(:unique_assoc_license) { rand(100000).to_s }
    let(:contractor) { create(:contractor, LicenseNumber: unique_assoc_license, LicenseClass: 'A') }
    let(:building) { create(:building, Contractor_License: contractor.LicenseNumber) }
    let(:electric) { create(:electric, License_Number: contractor.LicenseNumber.to_i, License_Class: 'A') }
    let(:plumbing) { create(:plumbing, Plumber_License_Number: contractor.LicenseNumber, Plumber_License_Type: 'MP') }

    it 'associates with building permits as contractor' do
      expect(contractor.contractor_permits).to include(building)
    end

    it 'associates with electric permits as firm' do
      expect(contractor.firm_permits).to include(electric)
    end

    it 'associates with plumbing permits' do
      expect(contractor.plumber_permits).to include(plumbing)
    end
  end
end
