require 'rails_helper'

RSpec.describe ReinspectionFee, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:inspection_type) }
    it { should validate_presence_of(:base_fee) }
    it { should validate_numericality_of(:base_fee).is_greater_than_or_equal_to(0) }
  end

  describe 'scopes' do
    describe '.active' do
      it 'returns only active fees' do
        active_fee = ReinspectionFee.create!(
          inspection_type: 'Final',
          base_fee: 50,
          is_active: true
        )
        ReinspectionFee.create!(
          inspection_type: 'Rough',
          base_fee: 75,
          is_active: false
        )
        expect(ReinspectionFee.active).to include(active_fee)
      end
    end
  end

  describe '.for' do
    before do
      ReinspectionFee.destroy_all
    end

    it 'finds fee by inspection type' do
      fee = ReinspectionFee.create!(
        inspection_type: 'Final',
        base_fee: 50,
        is_active: true
      )
      expect(ReinspectionFee.for('Final', 'All')).to eq(fee)
    end

    it 'prefers specific permit type over All' do
      all_fee = ReinspectionFee.create!(
        inspection_type: 'Final',
        permit_type: 'All',
        base_fee: 50,
        is_active: true
      )
      building_fee = ReinspectionFee.create!(
        inspection_type: 'Final',
        permit_type: 'Building',
        base_fee: 75,
        is_active: true
      )
      expect(ReinspectionFee.for('Final', 'Building')).to eq(building_fee)
    end
  end

  describe '#fee_for_count' do
    let(:fee) do
      ReinspectionFee.new(
        inspection_type: 'Final',
        base_fee: 50,
        second_fee: 100,
        third_fee: 200
      )
    end

    it 'returns base fee for first reinspection' do
      expect(fee.fee_for_count(0)).to eq(50)
    end

    it 'returns second fee for second reinspection' do
      expect(fee.fee_for_count(1)).to eq(100)
    end

    it 'returns third fee for third+ reinspection' do
      expect(fee.fee_for_count(2)).to eq(200)
      expect(fee.fee_for_count(5)).to eq(200)
    end

    context 'with nil fees' do
      before { fee.second_fee = nil; fee.third_fee = nil }

      it 'uses multiplier for second fee' do
        expect(fee.fee_for_count(1)).to eq(100) # 50 * 2
      end

      it 'uses multiplier for third fee' do
        expect(fee.fee_for_count(2)).to eq(150) # 50 * 3
      end
    end
  end
end
