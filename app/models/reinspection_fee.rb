class ReinspectionFee < ApplicationRecord
  validates :inspection_type, presence: true
  validates :base_fee, presence: true, numericality: { greater_than_or_equal_to: 0 }

  scope :active, -> { where(is_active: true) }

  def self.for(inspection_type, permit_type = 'All')
    return nil unless inspection_type.present?
    # First try to find specific permit type
    fee = active.find_by(inspection_type: inspection_type, permit_type: permit_type)
    return fee if fee
    # Fall back to 'All' if no specific type found
    active.find_by(inspection_type: inspection_type, permit_type: 'All')
  end

  def fee_for_count(count)
    case count
    when 0 then base_fee || 0
    when 1 then second_fee || (base_fee || 0) * 2
    else third_fee || (base_fee || 0) * 3
    end
  end
end
