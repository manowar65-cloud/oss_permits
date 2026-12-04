class FeeService
  def self.violation_fee_for(ticket)
    return 0 unless ticket.Issue.present?

    vf = ViolationFee.for_issue(ticket.Issue)
    return vf.first_offense_fee if vf

    0
  end

  def self.reinspection_fee_for(inspection)
    return 0 unless inspection.InspectionType.present?

    permit_type = inspection.permitType || 'All'
    rf = ReinspectionFee.for(inspection.InspectionType, permit_type)
    return 0 unless rf

    count = inspection.Reinspection_Count || 0
    rf.fee_for_count(count)
  end

  def self.certificate_fee_for(record)
    return 0 unless record

    if record.respond_to?(:Fee) && !record.Fee.nil? && record.Fee.to_d > 0
      return record.Fee
    end

    CertificateFee.for_record(record)
  end

  def self.permit_fee_for(permit)
    return 0 unless permit

    if permit.respond_to?(:Fee) && !permit.Fee.nil?
      permit.Fee
    elsif permit.respond_to?(:fee) && !permit.fee.nil?
      permit.fee
    elsif permit.respond_to?(:total_cost)
      permit.total_cost || 0
    else
      0
    end
  end

  def self.fee_for(paymentable_type, record)
    case paymentable_type
    when 'Ticket'
      violation_fee_for(record)
    when 'Inspection'
      reinspection_fee_for(record)
    when 'Cofo', 'Certinspection'
      certificate_fee_for(record)
    when 'Building', 'Electric', 'Plumbing'
      permit_fee_for(record)
    else
      0
    end
  end
end
