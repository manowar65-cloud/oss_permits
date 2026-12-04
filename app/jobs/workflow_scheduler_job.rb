class WorkflowSchedulerJob < ApplicationJob
  queue_as :workflow

  def perform
    return unless auto_transitions_enabled?

    Rails.logger.info("WorkflowSchedulerJob: Starting hourly workflow scheduler")

    transition_approved_to_payment_required
    update_permit_activity_timestamps
    backfill_expires_at

    Rails.logger.info("WorkflowSchedulerJob: Completed hourly workflow scheduler")
  end

  def auto_transitions_enabled?
    setting = Appsetting.first
    setting&.AutoTransitionEnabled == true
  end

  private

  def transition_approved_to_payment_required
    Rails.logger.info("WorkflowSchedulerJob: Checking for approved permits requiring payment")

    [Electric, Building, Plumbing].each do |permit_class|
      permits = permit_class.where(status: 4)
                           .where.not(approved_at: nil)
                           .where("approved_at < ?", 1.minute.ago)

      permits.find_each do |permit|
        begin
          if permit.may_require_payment?
            permit.require_payment!
            permit.save!
            Rails.logger.info("WorkflowSchedulerJob: Permit #{permit.Permit} transitioned to payment_required")
          end
        rescue AASM::InvalidTransition => e
          Rails.logger.warn("WorkflowSchedulerJob: Cannot transition permit #{permit.Permit}: #{e.message}")
        rescue StandardError => e
          Rails.logger.error("WorkflowSchedulerJob: Error transitioning permit #{permit.Permit}: #{e.message}")
        end
      end
    end
  end

  def update_permit_activity_timestamps
    Rails.logger.info("WorkflowSchedulerJob: Updating activity timestamps for issued permits")

    [Electric, Building, Plumbing].each do |permit_class|
      permits = permit_class.where(status: 10)
                           .where.not(issued_at: nil)
                           .where(is_ongoing: false)

      permits.find_each do |permit|
        begin
          permit.update_activity_timestamp if permit.respond_to?(:update_activity_timestamp)
        rescue StandardError => e
          Rails.logger.error("WorkflowSchedulerJob: Error updating activity for permit #{permit.Permit}: #{e.message}")
        end
      end
    end
  end

  def backfill_expires_at
    Rails.logger.info("WorkflowSchedulerJob: Backfilling expires_at for existing permits")

    [Electric, Building, Plumbing].each do |permit_class|
      # Set expires_at for approved permits that don't have it
      permits = permit_class.where(status: 4)
                           .where.not(approved_at: nil)
                           .where(expires_at: nil)

      permits.find_each do |permit|
        begin
          if permit.respond_to?(:expires_at=) && permit.respond_to?(:payment_expiration_days)
            expiration_date = permit.approved_at + permit.payment_expiration_days.days
            permit.update_column(:expires_at, expiration_date)
            Rails.logger.info("WorkflowSchedulerJob: Set expires_at for permit #{permit.Permit}")
          end
        rescue StandardError => e
          Rails.logger.error("WorkflowSchedulerJob: Error setting expires_at for permit #{permit.Permit}: #{e.message}")
        end
      end

      # Set expires_at for issued permits that don't have it
      permits = permit_class.where(status: 10)
                           .where.not(issued_at: nil)
                           .where(is_ongoing: false)
                           .where(expires_at: nil)

      permits.find_each do |permit|
        begin
          if permit.respond_to?(:expires_at=) && permit.respond_to?(:activity_window_days)
            expiration_date = permit.issued_at + permit.activity_window_days.days
            permit.update_column(:expires_at, expiration_date)
            Rails.logger.info("WorkflowSchedulerJob: Set expires_at for issued permit #{permit.Permit}")
          end
        rescue StandardError => e
          Rails.logger.error("WorkflowSchedulerJob: Error setting expires_at for permit #{permit.Permit}: #{e.message}")
        end
      end

      # Set expires_at for expired permits that were approved but never had expires_at set
      permits = permit_class.where(status: 13)
                           .where.not(approved_at: nil)
                           .where(expires_at: nil)

      permits.find_each do |permit|
        begin
          if permit.respond_to?(:expires_at=) && permit.respond_to?(:payment_expiration_days)
            expiration_date = permit.approved_at + permit.payment_expiration_days.days
            permit.update_column(:expires_at, expiration_date)
            Rails.logger.info("WorkflowSchedulerJob: Set expires_at for expired permit #{permit.Permit}")
          end
        rescue StandardError => e
          Rails.logger.error("WorkflowSchedulerJob: Error setting expires_at for permit #{permit.Permit}: #{e.message}")
        end
      end
    end
  end
end
