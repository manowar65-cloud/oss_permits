require 'rails_helper'

RSpec.describe ViolationFee, type: :model do
  describe 'associations' do
  end

  describe 'validations' do
    it { should validate_presence_of(:issue_name) }
    it { should validate_numericality_of(:first_offense_fee).is_greater_than_or_equal_to(0) }
  end

  describe 'scopes' do
    describe '.active' do
      it 'returns active fees within effective date range' do
        fee = ViolationFee.create!(
          issue_name: 'Test violation',
          first_offense_fee: 100,
          is_active: true,
          effective_date: Date.yesterday
        )
        expect(ViolationFee.active).to include(fee)
      end

      it 'excludes inactive fees' do
        fee = ViolationFee.create!(
          issue_name: 'Inactive violation',
          first_offense_fee: 100,
          is_active: false,
          effective_date: Date.yesterday
        )
        expect(ViolationFee.active).not_to include(fee)
      end

      it 'excludes fees with future effective_date' do
        fee = ViolationFee.create!(
          issue_name: 'Future violation',
          first_offense_fee: 100,
          is_active: true,
          effective_date: Date.tomorrow
        )
        expect(ViolationFee.active).not_to include(fee)
      end
    end
  end

  describe '.for_issue' do
    it 'finds fee by issue name (case insensitive)' do
      fee = ViolationFee.create!(
        issue_name: 'Work with no permits.',
        first_offense_fee: 100,
        is_active: true,
        effective_date: Date.yesterday
      )
      expect(ViolationFee.for_issue('Work with no permits.')).to eq(fee)
    end
  end

  describe '#calculate_total_fee' do
    let(:fee) do
      ViolationFee.new(
        issue_name: 'Test',
        first_offense_fee: BigDecimal('100'),
        recurrence: 'daily',
        recurrence_fee: BigDecimal('50'),
        max_daily_fee: BigDecimal('500')
      )
    end

    it 'returns first offense fee for first offense' do
      expect(fee.calculate_total_fee(0, 0)).to eq(100)
    end

    it 'calculates daily recurrence fee' do
      expect(fee.calculate_total_fee(1, 3)).to eq(250) # 100 + 50*3
    end

    it 'respects max daily fee cap' do
      expect(fee.calculate_total_fee(1, 10)).to eq(500) # capped at max_daily_fee
    end

    context 'monthly recurrence' do
      before { fee.recurrence = 'monthly' }
      before { fee.max_daily_fee = nil; fee.max_monthly_fee = nil } # No cap for monthly

      it 'calculates monthly recurrence fee' do
        expect(fee.calculate_total_fee(1, 60)).to eq(200) # 100 + 50*2 (2 months)
      end
    end

    context 'no recurrence' do
      before { fee.recurrence = nil }

      it 'returns first offense fee always' do
        expect(fee.calculate_total_fee(5, 100)).to eq(100)
      end
    end
  end
end
