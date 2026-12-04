class PermitExpirationJob < ApplicationJob
  queue_as :workflow

  def perform
    return unless auto_transitions_enabled?

    Rails.logger.info("PermitExpirationJob: Starting daily expiration check")

    check_payment_expiration
    check_activity_expiration

    Rails.logger.info("PermitExpirationJob: Completed daily expiration check")
  end

  def auto_transitions_enabled?
    setting = Appsetting.first
    setting&.AutoTransitionEnabled == true
  end

  private

  def check_payment_expiration
    Rails.logger.info("PermitExpirationJob: Checking for permits with expired payment windows")

    setting = Appsetting.first
    payment_days = setting&.PaymentExpirationDays || 30

    [Electric, Building, Plumbing].each do |permit_class|
      permits = permit_class.where(status: [4, 8])
                           .where.not(approved_at: nil)
                           .where("approved_at < ?", payment_days.days.ago)

      permits.find_each do |permit|
        next if permit.respond_to?(:is_ongoing?) && permit.is_ongoing?

        begin
          if permit.may_expire?
            permit.expire!
            permit.save!
            Rails.logger.info("PermitExpirationJob: Permit #{permit.Permit} expired (payment window)")
          end
        rescue AASM::InvalidTransition => e
          Rails.logger.warn("PermitExpirationJob: Cannot expire permit #{permit.Permit}: #{e.message}")
        rescue StandardError => e
          Rails.logger.error("PermitExpirationJob: Error expiring permit #{permit.Permit}: #{e.message}")
        end
      end
    end
  end

  def check_activity_expiration
    Rails.logger.info("PermitExpirationJob: Checking for issued permits with expired activity windows")

    setting = Appsetting.first
    activity_days = setting&.ActivityWindowDays || 60

    [Electric, Building, Plumbing].each do |permit_class|
      permits = permit_class.where(status: 10)
                           .where.not(issued_at: nil)
                           .where(is_ongoing: false)
                           .where("expires_at < ?", Time.current)

      permits.find_each do |permit|
        begin
          if permit.may_expire?
            permit.expire!
            permit.save!
            Rails.logger.info("PermitExpirationJob: Permit #{permit.Permit} expired (inactivity)")
          end
        rescue AASM::InvalidTransition => e
          Rails.logger.warn("PermitExpirationJob: Cannot expire permit #{permit.Permit}: #{e.message}")
        rescue StandardError => e
          Rails.logger.error("PermitExpirationJob: Error expiring permit #{permit.Permit}: #{e.message}")
        end
      end
    end
  end
end
