require 'rails_helper'

RSpec.describe CertificateFee, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:certificate_type) }
    it { should validate_presence_of(:fee) }
    it { should validate_numericality_of(:fee).is_greater_than_or_equal_to(0) }
    it { should validate_inclusion_of(:certificate_type).in_array(%w[cofo certinspection]) }
  end

  describe 'scopes' do
    describe '.active' do
      it 'returns only active fees' do
        active_fee = CertificateFee.create!(
          certificate_type: 'cofo',
          fee: 100,
          is_active: true
        )
        CertificateFee.create!(
          certificate_type: 'certinspection',
          fee: 75,
          is_active: false
        )
        expect(CertificateFee.active).to include(active_fee)
      end
    end

    describe '.for_type' do
      it 'finds fee by certificate type' do
        fee = CertificateFee.create!(
          certificate_type: 'cofo',
          fee: 100,
          is_active: true
        )
        expect(CertificateFee.for_type('cofo')).to eq(fee)
      end
    end
  end

  describe '.for_record' do
    before do
      CertificateFee.where(certificate_type: 'cofo').destroy_all
      CertificateFee.where(certificate_type: 'certinspection').destroy_all
    end

    it 'returns fee for Cofo record' do
      fee = CertificateFee.create!(certificate_type: 'cofo', fee: 100, is_active: true)
      cofo = Cofo.new
      expect(CertificateFee.for_record(cofo)).to eq(100)
    end

    it 'returns fee for Certinspection record' do
      fee = CertificateFee.create!(certificate_type: 'certinspection', fee: 75, is_active: true)
      cert = Certinspection.new
      expect(CertificateFee.for_record(cert)).to eq(75)
    end

    it 'returns 0 when no fee configured' do
      CertificateFee.destroy_all
      expect(CertificateFee.for_record(Cofo.new)).to eq(0)
    end
  end
end
