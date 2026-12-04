class WorkflowMailer < ActionMailer::Base
  default from: -> { default_from_address },
          reply_to: -> { reply_to_address }

  def permit_submitted(record, user)
    @record = record
    @user = user
    @permit_type = record.class.name
    @permit_number = record.try(:permit_number) || record.try(:PermitNumber)
    @applicant = record.try(:Name) || record.try(:ContractorName) || record.try(:applicant_name)
    @address = record.try(:Address) || record.try(:Site_Address) || record.try(:address)

    mail to: @user.email,
         subject: "New #{@permit_type} Permit Submitted - #{@permit_number}"
  end

  def permit_under_review(record, user)
    @record = record
    @user = user
    @permit_type = record.class.name
    @permit_number = record.try(:permit_number) || record.try(:PermitNumber)

    mail to: @user.email,
         subject: "Your #{@permit_type} Permit is Under Review - #{@permit_number}"
  end

  def inspection_required(record, user)
    @record = record
    @user = user
    @permit_type = record.class.name
    @permit_number = record.try(:permit_number) || record.try(:PermitNumber)
    @address = record.try(:Address) || record.try(:Site_Address) || record.try(:address)

    mail to: @user.email,
         subject: "Inspection Required - #{@permit_type} Permit #{@permit_number}"
  end

  def inspection_scheduled(record, user, inspection_date: nil)
    @record = record
    @user = user
    @permit_type = record.class.name
    @permit_number = record.try(:permit_number) || record.try(:PermitNumber)
    @inspection_date = inspection_date
    @address = record.try(:Address) || record.try(:Site_Address) || record.try(:address)

    mail to: @user.email,
         subject: "Inspection Scheduled - #{@permit_type} Permit #{@permit_number}"
  end

  def inspection_completed(record, user, inspection_result: nil)
    @record = record
    @user = user
    @permit_type = record.class.name
    @permit_number = record.try(:permit_number) || record.try(:PermitNumber)
    @inspection_result = inspection_result
    @address = record.try(:Address) || record.try(:Site_Address) || record.try(:address)

    mail to: @user.email,
         subject: "Inspection Completed - #{@permit_type} Permit #{@permit_number}"
  end

  def permit_approved(record, user)
    @record = record
    @user = user
    @permit_type = record.class.name
    @permit_number = record.try(:permit_number) || record.try(:PermitNumber)
    @fees = record.try(:total_cost) || record.try(:TotalCost) || record.try(:total_fees)
    @address = record.try(:Address) || record.try(:Site_Address) || record.try(:address)

    mail to: @user.email,
         subject: "Permit Approved - #{@permit_type} #{@permit_number}"
  end

  def payment_required(record, user)
    @record = record
    @user = user
    @permit_type = record.class.name
    @permit_number = record.try(:permit_number) || record.try(:PermitNumber)
    @amount_due = record.try(:total_cost) || record.try(:TotalCost) || record.try(:total_fees)

    mail to: @user.email,
         subject: "Payment Required - #{@permit_type} Permit #{@permit_number}"
  end

  def payment_received(record, user, payment_amount: nil)
    @record = record
    @user = user
    @permit_type = record.class.name
    @permit_number = record.try(:permit_number) || record.try(:PermitNumber)
    @payment_amount = payment_amount || record.try(:total_cost) || record.try(:TotalCost)

    mail to: @user.email,
         subject: "Payment Received - #{@permit_type} Permit #{@permit_number}"
  end

  def permit_issued(record, user)
    @record = record
    @user = user
    @permit_type = record.class.name
    @permit_number = record.try(:permit_number) || record.try(:PermitNumber)
    @issue_date = record.try(:issued_at) || Time.current
    @address = record.try(:Address) || record.try(:Site_Address) || record.try(:address)

    mail to: @user.email,
         subject: "Permit Issued - #{@permit_type} #{@permit_number}"
  end

  def permit_rejected(record, user, reason: nil)
    @record = record
    @user = user
    @permit_type = record.class.name
    @permit_number = record.try(:permit_number) || record.try(:PermitNumber)
    @rejection_reason = reason || "See permit for details"

    mail to: @user.email,
         subject: "Permit Rejected - #{@permit_type} #{@permit_number}"
  end

  def permit_expired(record, user)
    @record = record
    @user = user
    @permit_type = record.class.name
    @permit_number = record.try(:permit_number) || record.try(:PermitNumber)
    @expiration_date = record.try(:expires_at) || record.try(:expiration_date)

    mail to: @user.email,
         subject: "Permit Expired - #{@permit_type} #{@permit_number}"
  end

  private

  def default_from_address
    setting = Appsetting.first
    city_name = setting&.CityName || 'Permits Department'
    "#{city_name} Permits <#{setting&.Util_Email || 'noreply@permits.local'}>"
  end

  def reply_to_address
    setting = Appsetting.first
    setting&.Util_Email || 'noreply@permits.local'
  end
end
