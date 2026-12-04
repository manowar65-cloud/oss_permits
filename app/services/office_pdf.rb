# Shared letterhead, tables, and receipts for office-generated PDFs.
class OfficePdf
  NAVY = "0F2744"
  GOLD = "B8954A"
  SLATE = "5C6770"
  RULE = "D5DCE3"
  ROW = "F5F7F9"
  WHITE = "FFFFFF"

  def self.report(title:, headers:, rows:, subtitle: nil, summary_title: nil, summary_headers: nil, summary_rows: nil, align_right: [], summary_align_right: [])
    new(page_layout: :landscape, margin: 36).tap { |doc|
      doc.brand_header(title, subtitle: subtitle)
      if summary_rows.present?
        doc.pdf.fill_color NAVY
        doc.pdf.text (summary_title.presence || "Totals by month"), size: 11, style: :bold
        doc.pdf.fill_color "000000"
        doc.pdf.move_down 6
        doc.data_table(summary_headers || %w[Month Payments Total], summary_rows, align_right: summary_align_right)
        doc.pdf.move_down 14
      end
      doc.data_table(headers, rows, align_right: align_right)
      doc.page_footer
    }.render
  end

  def self.receipt(title:, fields:, amount: nil, copies: 2)
    new(margin: 48).tap { |doc|
      copies.times do |i|
        doc.pdf.start_new_page if i.positive?
        label = i.zero? ? "Payer copy" : "Office copy"
        doc.brand_header(title, subtitle: label)
        doc.kv_table(fields)
        doc.amount_block(amount) if amount.present?
        doc.closing_note
      end
      doc.page_footer
    }.render
  end

  def self.record_receipt(title:, record:, extra: {})
    money = ActionController::Base.helpers.number_to_currency(record.try(:Fee)) if record.respond_to?(:Fee)
    location = "#{record.try(:Street_Number)} #{record.try(:Street_Name)}".strip
    fields = {
      "Permit" => (record.try(:Permit) || record.try(:CONumber) || record.try(:id)).to_s,
      "Parcel" => record.try(:Parcel).to_s,
      "Owner" => (record.try(:Owner) || record.try(:Name)).to_s,
      "Location" => location.presence,
      "Description" => (record.try(:Description) || record.try(:Type)).to_s
    }.merge(extra).reject { |_, v| v.blank? }
    receipt(title: title, fields: fields, amount: money)
  end

  def self.payment_receipt(payment)
    record = payment.paymentable
    permit_number = record.try(:Permit) || record.try(:permit_number) || record.try(:id)
    address = "#{record.try(:Street_Number)} #{record.try(:Street_Name)}".strip.presence ||
              record.try(:Address) || "N/A"
    receipt(
      title: "Payment Receipt",
      amount: payment.formatted_amount,
      fields: {
        "Receipt" => payment.payment_number,
        "Status" => payment.formatted_status,
        "Record" => payment.paymentable_type.to_s,
        "Permit" => permit_number.to_s,
        "Address" => address.to_s,
        "Method" => payment.payment_method.to_s.titleize,
        "Paid" => payment.processed_at&.strftime("%B %-d, %Y") || "Pending",
        "Recorded" => payment.created_at.strftime("%B %-d, %Y %-I:%M %p")
      }.tap { |rows|
        rows["Stripe"] = payment.stripe_payment_intent_id if payment.stripe_payment_intent_id.present?
      }
    )
  end

  def self.letter
    new(margin: 64).tap do |doc|
      yield doc
      doc.page_footer
    end.render
  end

  def self.envelope(&block)
    new(margin: 36).tap do |doc|
      yield doc
    end.render
  end

  def self.document_notice(title:, send_to:, lines:, body:, meta: {})
    new(margin: 56).tap { |doc|
      doc.brand_header(title)
      doc.pdf.move_down 8
      doc.pdf.text "Send To", size: 9, style: :bold, color: SLATE
      Array(send_to).each { |line| doc.pdf.text line.to_s, size: 11 }
      doc.pdf.move_down 12
      doc.kv_table(meta) if meta.present?
      doc.pdf.move_down 8
      Array(lines).each { |line| doc.pdf.text line.to_s, size: 11 }
      doc.pdf.move_down 14
      doc.pdf.text body.to_s, size: 11, leading: 3
      doc.page_footer
    }.render
  end

  attr_reader :pdf

  def initialize(page_layout: :portrait, margin: 50, page_size: "LETTER")
    @setting = Appsetting.first
    @pdf = Prawn::Document.new(page_size: page_size, page_layout: page_layout, margin: margin)
    @pdf.font "Helvetica"
  end

  def render
    pdf.render
  end

  def brand_header(title, subtitle: nil)
    if logo_path
      pdf.image logo_path, height: 34, position: :left
      pdf.move_up 34
    end
    pdf.fill_color NAVY
    pdf.text city_name, size: 12, style: :bold, align: :right
    pdf.fill_color SLATE
    pdf.text "Inspectional Services", size: 9, align: :right
    address_lines.each { |line| pdf.text line, size: 8, align: :right, color: SLATE }
    pdf.move_down 8
    pdf.stroke_color GOLD
    pdf.line_width 2.5
    pdf.stroke_horizontal_rule
    pdf.line_width 0.5
    pdf.stroke_color RULE
    pdf.move_down 12
    pdf.fill_color NAVY
    pdf.text title.to_s, size: 16, style: :bold
    pdf.fill_color SLATE
    pdf.text subtitle.to_s, size: 9 if subtitle.present?
    pdf.text "Generated #{Time.current.strftime("%B %-d, %Y %-I:%M %p")}", size: 8
    pdf.fill_color "000000"
    pdf.move_down 14
  end

  def kv_table(fields)
    data = fields.to_a.map { |k, v| [k.to_s, v.to_s] }
    return if data.empty?

    pdf.table(data, width: pdf.bounds.width, cell_style: { size: 10, padding: [6, 8], borders: [:bottom], border_color: RULE }) do |t|
      t.column(0).font_style = :bold
      t.column(0).text_color = SLATE
      t.column(0).width = pdf.bounds.width * 0.28
      t.column(1).text_color = NAVY
    end
    pdf.move_down 12
  end

  def data_table(headers, rows, align_right: [])
    table = [Array(headers).map(&:to_s)] + Array(rows).map { |row| Array(row).map { |cell| cell.to_s } }
    return if table.empty?

    pdf.table(table, header: true, row_colors: [WHITE, ROW], width: pdf.bounds.width, cell_style: { size: 8, padding: [5, 6], border_color: RULE, border_width: 0.4 }) do |t|
      t.row(0).font_style = :bold
      t.row(0).background_color = NAVY
      t.row(0).text_color = WHITE
      t.row(0).border_color = NAVY
      ncols = table.first.size
      Array(align_right).each do |index|
        t.column(index).align = :right if index < ncols
      end
    end
  end

  def amount_block(amount)
    pdf.fill_color NAVY
    pdf.text "Amount", size: 9, style: :bold, color: SLATE
    pdf.text amount.to_s, size: 20, style: :bold
    pdf.fill_color "000000"
    pdf.move_down 16
  end

  def closing_note
    pdf.stroke_color RULE
    pdf.stroke_horizontal_rule
    pdf.move_down 8
    pdf.fill_color SLATE
    pdf.text "Keep this receipt for your records. Questions: #{city_name} Inspectional Services.", size: 8
    pdf.fill_color "000000"
  end

  def page_footer
    pdf.repeat(:all, dynamic: true) do
      pdf.bounding_box([0, -8], width: pdf.bounds.width, height: 18) do
        pdf.stroke_color GOLD
        pdf.line_width 1
        pdf.stroke_horizontal_rule
        pdf.move_down 4
        pdf.fill_color SLATE
        pdf.text "#{city_name}  |  Inspectional Services  |  Page #{pdf.page_number}", size: 8, align: :center
        pdf.fill_color "000000"
      end
    end
  end

  def city_name
    @setting&.CityName.presence || "Inspectional Services"
  end

  def address_lines
    street = @setting&.address.to_s
    city_line = [@setting&.city, @setting&.state].compact_blank.join(", ")
    city_line = [city_line, @setting&.zip_code].compact_blank.join(" ")
    [street, city_line].compact_blank
  end

  private

  def logo_path
    path = if @setting&.logo&.attached?
             ActiveStorage::Blob.service.path_for(@setting.logo.key)
           else
             Rails.root.join("app/assets/images/permitslogo.jpg").to_s
           end
    path if path.present? && File.exist?(path)
  end
end
