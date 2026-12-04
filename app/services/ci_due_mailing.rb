class CiDueMailing
  # No. 10 envelope: 9.5 in x 4.125 in.
  NUMBER_10 = [684, 297].freeze

  def self.letters_pdf(cis, setting)
    doc = OfficePdf.new(margin: 36)
    Array(cis).each_with_index do |ci, index|
      doc.pdf.start_new_page if index.positive?
      if ci.respond_to?(:cycle_created?) && ci.cycle_created?
        render_payment_letter(doc, ci, setting)
      else
        render_letter(doc, ci, setting)
      end
    end
    doc.page_footer
    doc.render
  end

  def self.envelopes_pdf(cis, setting)
    pdf = Prawn::Document.new(page_size: NUMBER_10, margin: 18)
    Array(cis).each_with_index do |ci, index|
      pdf.start_new_page if index.positive?
      render_envelope(pdf, ci, setting)
    end
    pdf.render
  end

  def self.payment_letters_pdf(cis, setting)
    doc = OfficePdf.new(margin: 36)
    Array(cis).each_with_index do |ci, index|
      doc.pdf.start_new_page if index.positive?
      render_payment_letter(doc, ci, setting)
    end
    doc.page_footer
    doc.render
  end

  def self.letter_pdf(ci, setting)
    letters_pdf([ci], setting)
  end

  def self.envelope_pdf(ci, setting)
    envelopes_pdf([ci], setting)
  end

  def self.render_letter(doc, ci, setting)
    pdf = doc.pdf
    draw_number_10_letter_frame(pdf, ci, setting)
    pdf.text "Re: Certificate of Inspection — Permit #{ci.Permit}", size: 11, style: :bold, color: OfficePdf::NAVY
    pdf.move_down 10
    pdf.text "Dear #{ci.mailing_name.presence || 'Owner'},", size: 11
    pdf.move_down 8
    pdf.text(
      "Our records show a Certificate of Inspection is due this month for the property at " \
      "#{ci.premises_line.presence || 'the address on file'}.",
      size: 11, leading: 3
    )
    pdf.move_down 8
    pdf.text "Certificate expires: #{ci.Date_Expires.strftime("%B %-d, %Y")}", size: 11 if ci.Date_Expires
    pdf.text "Notify period: #{ci.Notify_Month} #{ci.Notify_Year}", size: 11
    pdf.text "Description: #{ci.Description}", size: 11 if ci.Description.present?
    pdf.move_down 10
    pdf.text "Please contact Inspection Services to schedule the inspection.", size: 11
    render_closing(pdf, setting)
  end

  def self.render_payment_letter(doc, ci, setting)
    pdf = doc.pdf
    draw_number_10_letter_frame(pdf, ci, setting)
    pdf.text "Re: Certificate of Inspection fee — Permit #{ci.Permit}", size: 11, style: :bold, color: OfficePdf::NAVY
    pdf.move_down 10
    pdf.text "Dear #{ci.mailing_name.presence || 'Owner'},", size: 11
    pdf.move_down 8
    pdf.text(
      "A new Certificate of Inspection has been prepared for #{ci.premises_line.presence || 'the address on file'}. " \
      "Please submit the fee so an inspection can be scheduled.",
      size: 11, leading: 3
    )
    pdf.move_down 8
    fee = ActionController::Base.helpers.number_to_currency(ci.Fee) if ci.Fee
    pdf.text "Amount due: #{fee}", size: 12, style: :bold, color: OfficePdf::NAVY if fee
    pdf.text "Previous certificate: #{ci.Source_Permit}", size: 11 if ci.try(:Source_Permit).present?
    pdf.text "Description: #{ci.Description}", size: 11 if ci.Description.present?
    pdf.move_down 10
    pdf.text "After payment is received, Inspection Services will schedule the inspection. The certificate is issued when that inspection is passed.", size: 11, leading: 3
    render_closing(pdf, setting)
  end

  def self.render_closing(pdf, setting)
    pdf.move_down 16
    pdf.text "Sincerely,", size: 11
    pdf.move_down 14
    pdf.text "#{setting&.CityName.presence || "Inspection Services"} Inspection Services", size: 11, style: :bold
  end

  def self.draw_number_10_letter_frame(pdf, ci, setting)
    draw_fold_marks(pdf)
    pdf.canvas do
      pdf.bounding_box([54, 756], width: 280, height: 88) do
        pdf.fill_color OfficePdf::NAVY
        pdf.text setting&.CityName.to_s, size: 10, style: :bold
        pdf.fill_color OfficePdf::SLATE
        pdf.text "Inspectional Services", size: 8
        pdf.text setting&.address.to_s, size: 8
        city_line = [setting&.city, setting&.state].compact_blank.join(", ")
        pdf.text [city_line, setting&.zip_code].compact_blank.join(" "), size: 8
      end
      pdf.bounding_box([72, 648], width: 324, height: 90) do
        pdf.fill_color "000000"
        pdf.text ci.mailing_name.to_s, size: 11, style: :bold
        ci.mailing_address_lines.each { |line| pdf.text line, size: 11 }
      end
    end
    pdf.move_cursor_to(480)
    pdf.fill_color OfficePdf::SLATE
    pdf.text Date.current.strftime("%B %-d, %Y"), size: 10
    pdf.text "Fold on the tick marks. Insert into a No. 10 window envelope.", size: 8
    pdf.fill_color "000000"
    pdf.move_down 10
  end

  def self.draw_fold_marks(pdf)
    pdf.canvas do
      pdf.stroke_color "B0B7BE"
      pdf.line_width 0.5
      [264, 528].each do |from_top|
        y = 792 - from_top
        pdf.stroke_line [0, y], [14, y]
        pdf.stroke_line [598, y], [612, y]
      end
    end
  end

  def self.render_envelope(pdf, ci, setting)
    pdf.fill_color OfficePdf::NAVY
    pdf.text setting&.CityName.to_s, size: 9, style: :bold
    pdf.fill_color OfficePdf::SLATE
    pdf.text "Inspectional Services", size: 8
    pdf.text setting&.address.to_s, size: 8
    city_line = [setting&.city, setting&.state].compact_blank.join(", ")
    pdf.text [city_line, setting&.zip_code].compact_blank.join(" "), size: 8

    pdf.bounding_box([45, 99], width: 324, height: 81) do
      pdf.fill_color "000000"
      pdf.text ci.mailing_name.to_s, size: 11, style: :bold
      ci.mailing_address_lines.each { |line| pdf.text line, size: 11 }
    end
  end
  private_class_method :render_letter, :render_payment_letter, :render_envelope,
                       :render_closing, :draw_number_10_letter_frame, :draw_fold_marks
end
