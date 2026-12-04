class Payment < ApplicationRecord
  belongs_to :paymentable, polymorphic: true
  belongs_to :user, optional: true
  belongs_to :contractor, optional: true
  belongs_to :processed_by, class_name: 'User', foreign_key: 'processed_by_id', optional: true

  validates :payment_number, presence: true, uniqueness: true
  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :paymentable_type, presence: true
  validates :paymentable_id, presence: true
  validate :payer_present

  def payer_email
    user&.email || contractor&.email
  end

  def payer_name
    user&.name || contractor&.Name || payer_email
  end

  enum :status, { pending: 0, processing: 1, completed: 2, failed: 3, refunded: 4 }
  enum :payment_method, { credit_card: 0, debit_card: 1, ach: 2, cash: 3, check: 4, online: 5 }

  before_validation :set_payment_number, on: :create
  after_create :enqueue_payment_processing, if: :online_payment?

  scope :completed, -> { where(status: :completed) }
  scope :pending, -> { where(status: :pending) }
  scope :failed, -> { where(status: :failed) }
  scope :refunded, -> { where(status: :refunded) }
  scope :recent, -> { order(created_at: :desc) }
  scope :for_record, ->(record) { where(paymentable: record) }
  scope :today, -> { where('DATE(created_at) = DATE(?)', Time.current) }

  def mark_completed(stripe_payment_intent = nil)
    update(
      status: :completed,
      stripe_payment_intent_id: stripe_payment_intent,
      processed_at: Time.current
    )
  end

  def mark_failed(reason = nil)
    update(
      status: :failed,
      failure_reason: reason,
      processed_at: Time.current
    )
  end

  def mark_processing
    update(status: :processing)
  end

  def mark_refunded
    update(status: :refunded, processed_at: Time.current)
  end

  def online_payment?
    payment_method == 'online' || stripe_payment_intent_id.present?
  end

  def permit
    paymentable if paymentable_type.in?(['Building', 'Electric', 'Plumbing'])
  end

  def formatted_amount
    ActionController::Base.helpers.number_to_currency(amount)
  end

  def formatted_status
    status.titleize
  end

  def receipt_data
    {
      payment_number: payment_number,
      amount: amount,
      formatted_amount: formatted_amount,
      payment_method: payment_method.titleize,
      status: formatted_status,
      created_at: created_at,
      processed_at: processed_at,
      permit: permit_info,
      payer: payer_info
    }
  end

  private

  def set_payment_number
    return if payment_number.present?

    last_payment = Payment.order(id: :desc).first
    last_number = last_payment&.payment_number&.gsub('PAY', '')&.to_i || 0
    self.payment_number = "PAY#{(last_number + 1).to_s.rjust(6, '0')}"
  end

  def enqueue_payment_processing
    StripePaymentJob.perform_later(self) if stripe_payment_intent_id.present?
  end

  def permit_info
    return nil unless permit

    {
      type: paymentable_type,
      number: permit.try(:permit_number) || permit.try(:PermitNumber),
      address: permit.try(:Address) || permit.try(:Site_Address)
    }
  end

  def payer_present
    return if user_id.present? || contractor_id.present?

    errors.add(:base, "Payment must belong to a user or contractor")
  end

  def payer_info
    {
      name: payer_name,
      email: payer_email
    }
  end
end
