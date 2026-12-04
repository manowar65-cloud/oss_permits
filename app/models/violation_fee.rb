class ViolationFee < ApplicationRecord
  validates :issue_name, presence: true
  validates :first_offense_fee, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :recurrence, inclusion: { in: ['daily', 'monthly', nil], allow_blank: true }

  scope :active, -> {
    where(is_active: true)
      .where('effective_date IS NULL OR effective_date <= ?', Date.current)
      .where('expiration_date IS NULL OR expiration_date >= ?', Date.current)
  }

  def self.for_issue(issue_name)
    return nil unless issue_name.present?
    active.where('issue_name LIKE ?', "%#{issue_name}%").first
  end

  def calculate_total_fee(prior_offense_count = 0, days_since_first = 0)
    return first_offense_fee.to_f if prior_offense_count.zero?

    return first_offense_fee.to_f unless recurrence.present? && recurrence_fee.to_f > 0

    base = first_offense_fee.to_f
    case recurrence
    when 'daily'
      amount = base + (recurrence_fee.to_f * days_since_first)
      max_daily_fee ? [amount, max_daily_fee.to_f].min : amount
    when 'monthly'
      months = days_since_first / 30
      amount = base + (recurrence_fee.to_f * months)
      max_monthly_fee ? [amount, max_monthly_fee.to_f].min : amount
    else
      first_offense_fee.to_f
    end
  end
end
