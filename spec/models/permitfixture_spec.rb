require 'rails_helper'

RSpec.describe Permitfixture, type: :model do
  let(:permitfixture) { create(:permitfixture) }
  let(:plumbing) { create(:plumbing) }
  let(:plumbingfixture) { create(:plumbingfixture) }

  describe 'validations' do
    it { should validate_presence_of(:plumbing_fixture_id) }
    it { should validate_presence_of(:location) }
    it { should validate_presence_of(:quantity) }

    context 'with missing required fields' do
      it 'is invalid without plumbing_fixture_id' do
        invalid_fixture = build(:permitfixture, plumbing_fixture_id: nil)
        expect(invalid_fixture).not_to be_valid
        expect(invalid_fixture.errors[:plumbing_fixture_id]).to include("can't be blank")
      end

      it 'is invalid without location' do
        invalid_fixture = build(:permitfixture, location: nil)
        expect(invalid_fixture).not_to be_valid
        expect(invalid_fixture.errors[:location]).to include("can't be blank")
      end

      it 'is invalid without quantity' do
        invalid_fixture = build(:permitfixture, quantity: nil)
        expect(invalid_fixture).not_to be_valid
        expect(invalid_fixture.errors[:quantity]).to include("can't be blank")
      end
    end

    context 'plumbing_fixture_id validation' do
      it 'is valid with existing plumbing fixture' do
        valid_fixture = build(:permitfixture, plumbing_fixture_id: plumbingfixture.id)
        expect(valid_fixture).to be_valid
      end

      it 'is invalid with non-existent plumbing fixture id' do
        invalid_fixture = build(:permitfixture, plumbing_fixture_id: 99999)
        expect(invalid_fixture).not_to be_valid
        expect(invalid_fixture.errors[:plumbing_fixture_id]).to include("must correspond to a valid fixture")
      end
    end
  end

  describe 'associations' do
    it { should belong_to(:plumbing).optional }
    it { should have_one(:plumbingfixture).with_primary_key('plumbing_fixture_id').with_foreign_key('id') }

    context 'with associated records' do
      let(:fixture_with_plumbing) { create(:permitfixture, plumbing: plumbing) }

      it 'belongs to plumbing when associated' do
        expect(fixture_with_plumbing.plumbing).to eq(plumbing)
      end

      it 'has one plumbingfixture' do
        # The plumbingfixture should exist and have the correct id
        expect(fixture_with_plumbing.plumbingfixture).to be_present
        expect(fixture_with_plumbing.plumbingfixture.id).to eq(fixture_with_plumbing.plumbing_fixture_id)
      end
    end
  end

  describe 'database integration' do
    it 'can be created and saved' do
      expect(permitfixture).to be_persisted
      expect(permitfixture.plumbing_fixture_id).not_to be_nil
      expect(permitfixture.location).not_to be_nil
      expect(permitfixture.quantity).not_to be_nil
    end

    it 'has all required attributes' do
      expect(permitfixture.plumbing_fixture_id).to be_present
      expect(permitfixture.location).to be_present
      expect(permitfixture.quantity).to be_present
    end
  end

  describe 'custom validations' do
    describe '#valid_plumbing_fixture_id' do
      it 'passes validation with valid plumbing fixture id' do
        fixture = build(:permitfixture, plumbing_fixture_id: plumbingfixture.id)
        fixture.valid?
        expect(fixture.errors[:plumbing_fixture_id]).to be_empty
      end

      it 'fails validation with invalid plumbing fixture id' do
        fixture = build(:permitfixture, plumbing_fixture_id: 99999)
        fixture.valid?
        expect(fixture.errors[:plumbing_fixture_id]).to include("must correspond to a valid fixture")
      end

      it 'skips validation when plumbing_fixture_id is blank' do
        fixture = build(:permitfixture, plumbing_fixture_id: nil)
        fixture.send(:valid_plumbing_fixture_id)
        # Should not add errors when blank (presence validation handles this)
        expect(fixture.errors[:plumbing_fixture_id]).to be_empty
      end
    end
  end

  describe 'factory traits' do
    context 'default factory' do
      it 'creates valid permitfixture' do
        expect(permitfixture).to be_valid
      end

      it 'associates with plumbing' do
        expect(permitfixture.plumbing).to be_present
      end
    end

    context 'without_plumbing trait' do
      let(:fixture_without_plumbing) { create(:permitfixture, :without_plumbing) }

      it 'creates valid permitfixture without plumbing' do
        expect(fixture_without_plumbing).to be_valid
      end

      it 'has nil plumbing association' do
        expect(fixture_without_plumbing.plumbing).to be_nil
      end
    end
  end

  describe 'data integrity' do
    it 'maintains relationship with plumbingfixture' do
      fixture = create(:permitfixture)
      expect(fixture.plumbingfixture).to be_present
      expect(fixture.plumbingfixture.id).to eq(fixture.plumbing_fixture_id)
    end

    it 'handles quantity as integer' do
      fixture = create(:permitfixture, quantity: 5)
      expect(fixture.quantity).to eq(5)
      expect(fixture.quantity).to be_a(Integer)
    end
  end
end
