# Fills AcroForm fields on a PDF template with HexaPDF (no Java / pdf-stamper).
class PdfFormFiller
  attr_reader :doc

  def self.fill(template_path, fields)
    new(template_path).fill(fields)
  end

  def initialize(template_path)
    @doc = HexaPDF::Document.open(template_path.to_s)
    @form = @doc.acro_form
  end

  def fill(fields)
    if @form
      fields.each { |name, value| set_field(name, value) }
      @form.flatten rescue nil
    end
    self
  end

  def write(path)
    @doc.write(path.to_s)
    path.to_s
  end

  private

  def set_field(name, value)
    return if value.nil?

    field = @form.field_by_name(name.to_s)
    return unless field

    field.field_value = value.to_s
  rescue StandardError
    nil
  end
end
