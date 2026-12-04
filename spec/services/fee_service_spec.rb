require 'rails_helper'

RSpec.describe FeeService, type: :model do
  describe '.violation_fee_for' do
    let(:ticket) { Ticket.new(Issue: 'Work with no permits.') }

    before do
      @fee = ViolationFee.create!(
        issue_name: 'Work with no permits.',
        first_offense_fee: 100,
        is_active: true,
        effective_date: Date.yesterday
      )
    end

    it 'returns fee for matching issue' do
      expect(FeeService.violation_fee_for(ticket)).to eq(100)
    end

    it 'returns 0 for nil issue' do
      ticket.Issue = nil
      expect(FeeService.violation_fee_for(ticket)).to eq(0)
    end

    it 'returns 0 when no matching fee found' do
      ticket.Issue = 'Unknown violation'
      expect(FeeService.violation_fee_for(ticket)).to eq(0)
    end
  end

  describe '.reinspection_fee_for' do
    let(:inspection) { Inspection.new(InspectionType: 'Final') }

    before do
      @fee = ReinspectionFee.create!(
        inspection_type: 'Final',
        base_fee: 50,
        second_fee: 100,
        third_fee: 200,
        is_active: true
      )
    end

    it 'returns base fee for first reinspection' do
      inspection.Reinspection_Count = 0
      expect(FeeService.reinspection_fee_for(inspection)).to eq(50)
    end

    it 'returns correct fee based on reinspection count' do
      inspection.Reinspection_Count = 1
      expect(FeeService.reinspection_fee_for(inspection)).to eq(100)
    end
  end

  describe '.certificate_fee_for' do
    it 'returns fee for Cofo' do
      CertificateFee.create!(certificate_type: 'cofo', fee: 100, is_active: true)
      cofo = Cofo.new
      expect(FeeService.certificate_fee_for(cofo)).to eq(100)
    end

    it 'returns fee for Certinspection' do
      CertificateFee.create!(certificate_type: 'certinspection', fee: 75, is_active: true)
      cert = Certinspection.new
      expect(FeeService.certificate_fee_for(cert)).to eq(75)
    end

    it 'uses the Fee on the certificate when it is set' do
      CertificateFee.where(certificate_type: 'certinspection').delete_all
      cert = Certinspection.new(Fee: 100)
      expect(FeeService.certificate_fee_for(cert)).to eq(100)
    end

    it 'prefers the Fee on the CI over the catalog amount' do
      CertificateFee.create!(certificate_type: 'certinspection', fee: 75, is_active: true)
      cert = Certinspection.new(Fee: 125)
      expect(FeeService.certificate_fee_for(cert)).to eq(125)
    end

    it 'uses the Fee on a Cofo when it is set' do
      CertificateFee.where(certificate_type: 'cofo').delete_all
      cofo = Cofo.new(Fee: 50)
      expect(FeeService.certificate_fee_for(cofo)).to eq(50)
    end
  end

  describe '.permit_fee_for' do
    it 'returns Fee column for Building permit' do
      building = Building.new(Fee: 500)
      expect(FeeService.permit_fee_for(building)).to eq(500)
    end

    it 'returns Fee column for Electric permit' do
      electric = Electric.new(Fee: 300)
      expect(FeeService.permit_fee_for(electric)).to eq(300)
    end

    it 'returns Fee column for Plumbing permit' do
      plumbing = Plumbing.new(Fee: 250)
      expect(FeeService.permit_fee_for(plumbing)).to eq(250)
    end

    it 'falls back to total_cost if Fee is nil' do
      building = Building.new(Fee: nil, total_cost: 500)
      expect(FeeService.permit_fee_for(building)).to eq(500)
    end

    it 'returns 0 for nil permit' do
      expect(FeeService.permit_fee_for(nil)).to eq(0)
    end
  end

  describe '.fee_for' do
    it 'dispatches to correct fee type' do
      ticket = Ticket.new(Issue: 'Test')
      ViolationFee.create!(issue_name: 'Test', first_offense_fee: 50, is_active: true, effective_date: Date.yesterday)
      expect(FeeService.fee_for('Ticket', ticket)).to eq(50)
    end

    it 'returns 0 for unknown type' do
      expect(FeeService.fee_for('Unknown', nil)).to eq(0)
    end
  end
end
