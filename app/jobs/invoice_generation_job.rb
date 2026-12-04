class InvoiceGenerationJob < ActiveJob::Base
  queue_as :default

  def perform(record_type, record_id)
    record = record_type.constantize.find_by(id: record_id)
    return unless record

    # Only generate invoices for records that require payment
    return unless record.status == 8 # payment_required

    # Check if invoice already exists
    return if invoice_already_exists?(record)

    # Generate invoice
    generate_invoice(record)

    Rails.logger.info("Invoice generated for #{record.class.name}##{record.id}")
  rescue StandardError => e
    Rails.logger.error("Failed to generate invoice for #{record_type}##{record_id}: #{e.message}")
    # Could retry or notify administrators here
  end

  private

  def invoice_already_exists?(record)
    # Check if an invoice already exists for this record
    # In a real implementation, this would check an invoices table
    # For now, just check for a simple flag or file
    record.respond_to?(:invoice_generated) && record.invoice_generated
  end

  def generate_invoice(record)
    invoice_data = build_invoice_data(record)

    # Save invoice to database or file system
    save_invoice(record, invoice_data)

    # Send invoice notification
    send_invoice_notification(record, invoice_data)

    # Mark invoice as generated
    mark_invoice_generated(record)
  end

  def build_invoice_data(record)
    {
      invoice_number: generate_invoice_number(record),
      record_type: record.class.name,
      record_id: record.id,
      permit_number: record.try(:Permit) || "N/A",
      description: build_description(record),
      amount_due: calculate_total_amount(record),
      line_items: build_line_items(record),
      due_date: record.due_date || 30.days.from_now,
      issued_date: Time.current,
      bill_to: build_billing_address(record),
      tax_rate: calculate_tax_rate(record),
      taxes: calculate_taxes(record),
      total_amount: calculate_total_amount(record)
    }
  end

  def generate_invoice_number(record)
    # Generate a unique invoice number
    # Format: INV-YYYY-NNNNNN
    year = Time.current.year
    sequence = SecureRandom.random_number(1000000).to_s.rjust(6, '0')
    "INV-#{year}-#{sequence}"
  end

  def build_description(record)
    case record.class.name.downcase
    when 'building'
      "Building Permit Application and Fees - #{record.try(:Description) || 'N/A'}"
    when 'electric'
      "Electrical Permit Application and Fees - #{record.try(:Description) || 'N/A'}"
    when 'plumbing'
      "Plumbing Permit Application and Fees - #{record.try(:Description) || 'N/A'}"
    else
      "#{record.class.name} Permit Application and Fees"
    end
  end

  def build_line_items(record)
    line_items = []

    # Base permit fee
    if record.respond_to?(:total_cost) && record.total_cost && record.total_cost > 0
      line_items << {
        description: "Permit Application Fee",
        quantity: 1,
        unit_price: record.total_cost,
        total: record.total_cost
      }
    end

    # Additional fees could be added here (inspection fees, etc.)

    line_items
  end

  def calculate_total_amount(record)
    base_amount = record.respond_to?(:total_cost) && record.total_cost ? record.total_cost : 0
    taxes = calculate_taxes(record)
    base_amount + taxes
  end

  def calculate_tax_rate(record)
    # Default tax rate - could be configurable per jurisdiction
    0.08 # 8%
  end

  def calculate_taxes(record)
    base_amount = record.respond_to?(:total_cost) && record.total_cost ? record.total_cost : 0
    (base_amount * calculate_tax_rate(record)).round(2)
  end

  def build_billing_address(record)
    # Try to get billing address from contractor or permit information
    if record.respond_to?(:contractor) && record.contractor
      contractor = record.contractor
      {
        name: contractor.try(:ContractorName) || contractor.try(:name) || "Unknown",
        address: contractor.try(:Address) || "Unknown",
        city: contractor.try(:City) || "Unknown",
        state: contractor.try(:State) || "Unknown",
        zip: contractor.try(:Zip) || "Unknown",
        email: contractor.try(:Email) || "Unknown"
      }
    else
      {
        name: record.try(:Owner) || "Unknown",
        address: record.try(:Address) || "Unknown",
        city: "Unknown",
        state: "Unknown",
        zip: "Unknown",
        email: "Unknown"
      }
    end
  end

  def save_invoice(record, invoice_data)
    # In a real implementation, this would save to an invoices table
    # For now, just log the invoice data
    Rails.logger.info("Invoice generated: #{invoice_data.to_json}")

    # Could also generate PDF here using Prawn or similar
    # generate_pdf_invoice(invoice_data)
  end

  def send_invoice_notification(record, invoice_data)
    # Find recipients (contractor, assigned user, etc.)
    recipients = find_invoice_recipients(record)

    recipients.each do |user|
      create_invoice_notification(record, user, invoice_data)
      send_invoice_email(record, user, invoice_data)
    end
  end

  def find_invoice_recipients(record)
    recipients = []

    # Add contractor if they have a user account
    if record.respond_to?(:contractor) && record.contractor
      contractor_user = User.find_by(email: record.contractor.Email)
      recipients << contractor_user if contractor_user
    end

    # Add assigned user
    if record.respond_to?(:assigned_to) && record.assigned_to
      assigned_user = User.find_by(id: record.assigned_to)
      recipients << assigned_user if assigned_user
    end

    # Add clerks who handle billing
    clerks = User.with_role_key(:clerk)
    recipients.concat(clerks)

    recipients.uniq
  end

  def create_invoice_notification(record, user, invoice_data)
    return unless defined?(InAppNotification) && InAppNotification.table_exists?

    InAppNotification.create!(
      user_id: user.id,
      data: {
        type: 'invoice_generated',
        record_type: record.class.name,
        record_id: record.id,
        invoice_number: invoice_data[:invoice_number],
        amount_due: invoice_data[:total_amount],
        due_date: invoice_data[:due_date],
        message: "Invoice #{invoice_data[:invoice_number]} generated for #{record.class.name} ##{record.try(:Permit) || record.id}",
        sent_at: Time.current
      },
      read: false
    )
  end

  def send_invoice_email(record, user, invoice_data)
    # In a real implementation, this would send actual emails with PDF attachment
    # For now, just log the intent
    Rails.logger.info("Would send invoice email to #{user.email} for invoice #{invoice_data[:invoice_number]}")
  end

  def mark_invoice_generated(record)
    # Mark that invoice has been generated
    # In a real implementation, this would set a flag in the database
    if record.respond_to?(:invoice_generated=)
      record.update_column(:invoice_generated, true)
    end
  end
end