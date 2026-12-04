class CertificateFee < ApplicationRecord
  validates :certificate_type, presence: true
  validates :fee, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :certificate_type, inclusion: { in: ['cofo', 'certinspection'] }

  scope :active, -> { where(is_active: true) }

  def self.for_type(type)
    active.find_by(certificate_type: type)
  end

  def self.for_record(record)
    return 0 unless record
    type = record.class.name.underscore
    type = 'certinspection' if type == 'cert_inspection'
    cf = for_type(type)
    cf ? cf.fee : 0
  end
end
