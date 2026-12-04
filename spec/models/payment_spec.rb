require 'rails_helper'

RSpec.describe Payment, type: :model do
  let(:user) { create(:user) }
  let(:building) { create(:building) }
  let(:payment) { create(:payment, paymentable: building, user: user) }

  describe 'associations' do
    it { should belong_to(:paymentable) }
    it { should belong_to(:user) }
    it { should belong_to(:processed_by).class_name('User').with_foreign_key('processed_by_id').optional }
  end

  describe 'validations' do
    it 'requires amount to be positive' do
      payment = build(:payment, amount: 0)
      expect(payment).not_to be_valid
    end

    it 'requires paymentable_type' do
      payment = build(:payment, paymentable_type: nil)
      expect(payment).not_to be_valid
    end

    it 'requires user_id' do
      payment = build(:payment, user_id: nil)
      expect(payment).not_to be_valid
    end
  end

  describe 'enums' do
    it { should define_enum_for(:status).with_values(pending: 0, processing: 1, completed: 2, failed: 3, refunded: 4) }
    it { should define_enum_for(:payment_method).with_values(credit_card: 0, debit_card: 1, ach: 2, cash: 3, check: 4, online: 5) }
  end

  describe 'scopes' do
    let!(:completed_payment) { create(:payment, :completed, paymentable: building) }
    let!(:pending_payment) { create(:payment, :pending, paymentable: building) }
    let!(:failed_payment) { create(:payment, :failed, paymentable: building) }

    describe '.completed' do
      it 'returns completed payments' do
        expect(Payment.completed).to include(completed_payment)
        expect(Payment.completed).not_to include(pending_payment, failed_payment)
      end
    end

    describe '.pending' do
      it 'returns pending payments' do
        expect(Payment.pending).to include(pending_payment)
        expect(Payment.pending).not_to include(completed_payment, failed_payment)
      end
    end

    describe '.failed' do
      it 'returns failed payments' do
        expect(Payment.failed).to include(failed_payment)
        expect(Payment.failed).not_to include(completed_payment, pending_payment)
      end
    end

    describe '.for_record' do
      it 'returns payments for specific record' do
        expect(Payment.for_record(building)).to include(completed_payment, pending_payment, failed_payment)
      end
    end

    describe '.recent' do
      it 'returns payments ordered by created_at desc' do
        expect(Payment.recent.first).to eq(failed_payment)
      end
    end
  end

  describe '#mark_completed' do
    let(:payment) { create(:payment, :pending, paymentable: building) }

    it 'updates status to completed and sets processed_at' do
      expect {
        payment.mark_completed('pi_test_123')
      }.to change(payment, :status).to('completed')
       .and change(payment, :stripe_payment_intent_id).to('pi_test_123')
       .and change(payment, :processed_at).to be_within(1.second).of(Time.current)
    end
  end

  describe '#mark_failed' do
    let(:payment) { create(:payment, :pending, paymentable: building) }

    it 'updates status to failed and sets failure_reason' do
      expect {
        payment.mark_failed('Card declined')
      }.to change(payment, :status).to('failed')
       .and change(payment, :failure_reason).to('Card declined')
       .and change(payment, :processed_at).to be_within(1.second).of(Time.current)
    end
  end

  describe '#mark_processing' do
    let(:payment) { create(:payment, :pending, paymentable: building) }

    it 'updates status to processing' do
      expect {
        payment.mark_processing
      }.to change(payment, :status).to('processing')
    end
  end

  describe '#mark_refunded' do
    let(:payment) { create(:payment, :completed, paymentable: building) }

    it 'updates status to refunded and sets processed_at' do
      expect {
        payment.mark_refunded
      }.to change(payment, :status).to('refunded')
       .and change(payment, :processed_at).to be_within(1.second).of(Time.current)
    end
  end

  describe '#online_payment?' do
    context 'with online payment method' do
      let(:payment) { build(:payment, payment_method: :online) }
      it 'returns true' do
        expect(payment.online_payment?).to be true
      end
    end

    context 'with stripe_payment_intent_id' do
      let(:payment) { build(:payment, stripe_payment_intent_id: 'pi_test_123') }
      it 'returns true' do
        expect(payment.online_payment?).to be true
      end
    end

    context 'with cash payment' do
      let(:payment) { build(:payment, payment_method: :cash) }
      it 'returns false' do
        expect(payment.online_payment?).to be false
      end
    end
  end

  describe '#formatted_amount' do
    let(:payment) { build(:payment, amount: 150.50) }
    it 'returns formatted currency' do
      expect(payment.formatted_amount).to eq('$150.50')
    end
  end

  describe '#formatted_status' do
    let(:payment) { build(:payment, status: :completed) }
    it 'returns titleized status' do
      expect(payment.formatted_status).to eq('Completed')
    end
  end

  describe '#permit' do
    context 'with Building paymentable' do
      let(:payment) { build(:payment, paymentable: building) }
      it 'returns the permit' do
        expect(payment.permit).to eq(building)
      end
    end

    context 'with non-permit paymentable' do
      let(:payment) { build(:payment, paymentable_type: 'User', paymentable_id: 1) }
      it 'returns nil' do
        expect(payment.permit).to be_nil
      end
    end
  end

  describe 'payment_number generation' do
    it 'generates a payment number on create' do
      payment = create(:payment, paymentable: building, user: user)
      expect(payment.payment_number).to be_present
      expect(payment.payment_number).to match(/^PAY\d+$/)
    end

    it 'generates sequential payment numbers' do
      payment1 = create(:payment, paymentable: building, user: user)
      payment2 = create(:payment, paymentable: building, user: user)
      
      num1 = payment1.payment_number.gsub('PAY', '').to_i
      num2 = payment2.payment_number.gsub('PAY', '').to_i
      
      expect(num2).to eq(num1 + 1)
    end

    it 'does not regenerate payment_number if already set' do
      payment = create(:payment, paymentable: building, user: user, payment_number: 'PAY999999')
      expect(payment.payment_number).to eq('PAY999999')
    end
  end

  describe '#receipt_data' do
    let(:payment) { create(:payment, :completed, paymentable: building, user: user) }
    
    it 'returns hash with receipt information' do
      data = payment.receipt_data
      expect(data[:payment_number]).to eq(payment.payment_number)
      expect(data[:amount]).to eq(payment.amount)
      expect(data[:formatted_amount]).to eq(payment.formatted_amount)
      expect(data[:status]).to eq(payment.formatted_status)
    end
  end
end
