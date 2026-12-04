class Licenseclass < ActiveRecord::Base
  validates :Name, presence: true
  validates :code, presence: true
  validates :code, uniqueness: { scope: :state, case_sensitive: false }, if: -> { code.present? }

  # License lookup is always class + number (e.g. E 28939).
  # MA 237 CMR: A Master, B Journeyman, C Systems Contractor, D Systems Technician.
  # This municipality also uses E / EE / JR / MR / AA from the original permit forms.
  CATALOG = [
    { code: "A",  name: "Master Electrician", trade: "Electric", state: "MA", slot: "applicant",
      description: "MGL c. 141 § 3 certificate A. Individual master; supervises journeymen. A company pulling permits also needs A1." },
    { code: "B",  name: "Journeyman Electrician (Class B)", trade: "Electric", state: "MA", slot: "licensee",
      description: "Official MA 237 CMR Class B journeyman." },
    { code: "E",  name: "Journeyman Electrician", trade: "Electric", state: "MA", slot: "licensee",
      description: "Municipal/historical journeyman code on MA permit forms (E 28939)." },
    { code: "C",  name: "Systems Contractor", trade: "Electric", state: "MA", slot: "applicant",
      description: "MGL c. 141 § 3 certificate C. Low-voltage / fire-security contracting business (individual)." },
    { code: "D",  name: "Systems Technician", trade: "Electric", state: "MA", slot: "licensee",
      description: "MGL c. 141 § 3 certificate D. Low-voltage / fire-security technician." },
    { code: "A1", name: "Electrical Business", trade: "Electric", state: "MA", slot: "business",
      description: "237 CMR 16.03 business-entity license. Mass.gov: only a Master can obtain A1; the firm needs a Master as Licensee of Record. Towns may require the A1 number to pull permits as a company. An individual Master working in their own name is still A, not A1." },
    { code: "C1", name: "Systems Business", trade: "Electric", state: "MA", slot: "business",
      description: "237 CMR 16.03 systems business-entity license. Mass.gov: Systems Contractor (C) is the Licensee of Record for a C1." },
    { code: "AA", name: "Master Electrician (AA)", trade: "Electric", state: "MA", slot: "applicant",
      description: "Alternate master code used on historical permit records." },
    { code: "MR", name: "Master Restricted", trade: "Electric", state: "MA", slot: "applicant",
      description: "Restricted master electrician." },
    { code: "JR", name: "Journeyman Restricted", trade: "Electric", state: "MA", slot: "licensee",
      description: "Restricted journeyman electrician." },
    { code: "EE", name: "Journeyman Electrician (EE)", trade: "Electric", state: "MA", slot: "licensee",
      description: "Alternate journeyman code used on historical permit records." },
    { code: "S",  name: "Systems / Security", trade: "Electric", state: "MA", slot: "both",
      description: "Security / fire-alarm systems license." },
    { code: "MP", name: "Master Plumber", trade: "Plumbing", state: "MA", slot: "both",
      description: "Massachusetts master plumber." },
    { code: "JP", name: "Journeyman Plumber", trade: "Plumbing", state: "MA", slot: "both",
      description: "Massachusetts journeyman plumber." },
    { code: "MG", name: "Master Gas Fitter", trade: "Gas", state: "MA", slot: "both",
      description: "Massachusetts master gas fitter." },
    { code: "JG", name: "Journeyman Gas Fitter", trade: "Gas", state: "MA", slot: "both",
      description: "Massachusetts journeyman gas fitter." },
    { code: "CS", name: "Construction Supervisor", trade: "Building", state: "MA", slot: "both",
      description: "Massachusetts construction supervisor (CSL)." },
    { code: "HIC", name: "Home Improvement Contractor", trade: "Building", state: "MA", slot: "both",
      description: "Massachusetts HIC registration." },
    { code: "AR", name: "Architect", trade: "Building", state: "MA", slot: "both",
      description: "Registered architect." },
    { code: "PE", name: "Engineer", trade: "Building", state: "MA", slot: "both",
      description: "Professional engineer." },
    { code: "E-1", name: "Unlimited Electrical Contractor", trade: "Electric", state: "CT", slot: "applicant",
      description: "Connecticut E-1 unlimited electrical contractor." },
    { code: "E-2", name: "Unlimited Electrical Journeyperson", trade: "Electric", state: "CT", slot: "licensee",
      description: "Connecticut E-2 unlimited electrical journeyperson." },
    { code: "C-5", name: "Limited Electrical Contractor", trade: "Electric", state: "CT", slot: "applicant",
      description: "Connecticut C-5 limited electrical contractor." },
    { code: "C-6", name: "Limited Electrical Journeyperson", trade: "Electric", state: "CT", slot: "licensee",
      description: "Connecticut C-6 limited electrical journeyperson." },
    { code: "L-5", name: "Low Voltage Contractor", trade: "Electric", state: "CT", slot: "applicant",
      description: "Connecticut L-5 low-voltage contractor." },
    { code: "L-6", name: "Low Voltage Journeyperson", trade: "Electric", state: "CT", slot: "licensee",
      description: "Connecticut L-6 low-voltage journeyperson." },
    { code: "A",  name: "Master Electrician", trade: "Electric", state: "RI", slot: "applicant",
      description: "Rhode Island master electrician." },
    { code: "B",  name: "Journeyman Electrician", trade: "Electric", state: "RI", slot: "licensee",
      description: "Rhode Island journeyman electrician." },
    { code: "ME", name: "Master Electrician", trade: "Electric", state: "NH", slot: "applicant",
      description: "New Hampshire master electrician." },
    { code: "JE", name: "Journeyman Electrician", trade: "Electric", state: "NH", slot: "licensee",
      description: "New Hampshire journeyman electrician." },
    { code: "MS", name: "Master Electrician", trade: "Electric", state: "ME", slot: "applicant",
      description: "Maine master electrician." },
    { code: "JY", name: "Journeyman Electrician", trade: "Electric", state: "ME", slot: "licensee",
      description: "Maine journeyman electrician." },
    { code: "ME", name: "Master Electrician", trade: "Electric", state: "VT", slot: "applicant",
      description: "Vermont master electrician." },
    { code: "JE", name: "Journeyman Electrician", trade: "Electric", state: "VT", slot: "licensee",
      description: "Vermont journeyman electrician." }
  ].freeze

  ALIASES = {
    "A" => ["A", "Master Electrician"],
    "E" => ["E", "Journeyman Electrician"],
    "B" => ["B", "Journeyman Electrician (Class B)"],
    "C" => ["C", "Systems Contractor"],
    "D" => ["D", "Systems Technician"],
    "A1" => ["A1", "Electrical Business", "Electrical Business License"],
    "C1" => ["C1", "Systems Business", "Systems Business License"],
    "AA" => ["AA", "Master Electrician (AA)"],
    "MR" => ["MR", "Master Restricted"],
    "JR" => ["JR", "Journeyman Restricted"],
    "EE" => ["EE", "Journeyman Electrician (EE)"],
    "S" => ["S", "Systems / Security"],
    "MP" => ["MP", "Master Plumber"],
    "JP" => ["JP", "Journeyman Plumber"],
    "MG" => ["MG", "Master Gas Fitter", "Master Gasfitter", "Master GasFitter"],
    "JG" => ["JG", "Journeyman Gas Fitter", "Journeyman Gasfitter", "Journeyman GasFitter"],
    "CS" => ["CS", "Construction Supervisor"],
    "HIC" => ["HIC", "Home Improvement Contractor"],
    "AR" => ["AR", "Architect"],
    "PE" => ["PE", "Engineer"]
  }.freeze

  def value
    code.presence || self.Name
  end

  def label
    title = self.Name.presence || description
    code.present? ? "#{code} — #{title}" : title.to_s
  end

  TRADES = %w[Electric Plumbing Gas Building].freeze
  SLOTS = %w[applicant licensee business both].freeze

  def self.normalize(value)
    raw = value.to_s.strip
    return if raw.blank?

    upper = raw.upcase
    return upper if ALIASES.key?(upper)

    ALIASES.each do |code, names|
      return code if names.any? { |n| n.casecmp?(raw) }
    end

    if column_names.include?("code")
      row = coded.find_by(code: upper) || coded.where("LOWER(Name) = ?", raw.downcase).first
      return row.code if row&.code.present?
    end

    raw
  end

  def self.catalog_code?(value)
    code = normalize(value)
    return false if code.blank?
    return true if ALIASES.key?(code)
    column_names.include?("code") && coded.exists?(code: code)
  end

  def self.coded
    return all unless column_names.include?("code")

    where.not(code: [nil, ""])
  end

  def self.match_keys(value)
    code = normalize(value)
    return [] if code.blank?

    keys = ALIASES[code] || [code]
    (keys + [code, value.to_s.strip]).uniq
  end

  def self.for_permit(trade, slot = nil)
    scope = coded
    scope = scope.where(trade: trade) if trade.present?
    if slot.present?
      scope = scope.where(slot: [slot.to_s, "both"])
    end
    scope.order(:state, :code)
  end

  def self.options_for(trade: nil, slot: nil, current: nil)
    opts = for_permit(trade, slot).map { |row| [row.label, row.code.presence || row.Name] }
    raw = current.to_s.strip
    return opts if raw.blank?

    value = normalize(raw).presence || raw
    return opts if opts.any? { |(_, v)| v.to_s.casecmp?(value) }

    labeled = where(code: value).where.not(code: [nil, ""]).first
    label = labeled ? labeled.label : raw
    [[label, value]] + opts
  end

  def self.selected_code(value)
    raw = value.to_s.strip
    return if raw.blank?

    normalize(raw).presence || raw
  end

  def self.keys_for_trades(*trades)
    names = trades.flatten.compact.map(&:to_s).reject(&:blank?)
    return [] if names.empty?

    rows = where(trade: names).to_a
    rows.flat_map { |row| match_keys(row.code.presence || row.Name) + [row.Name] }.compact.uniq
  end

  def self.seed_catalog!
    CATALOG.each do |row|
      rec = find_or_initialize_by(state: row[:state], code: row[:code])
      rec.Name = row[:name] if rec.Name.blank?
      rec.description = row[:description] if rec.respond_to?(:description=) && rec.description.blank?
      rec.trade = row[:trade] if rec.respond_to?(:trade=) && rec.trade.blank?
      rec.slot = row[:slot] if rec.respond_to?(:slot=) && rec.slot.blank?
      rec.save!
    end
  end

  def in_use?
    keys = Licenseclass.match_keys(code.presence || self.Name)
    return false if keys.empty?

    Contractor.where(LicenseClass: keys).exists? ||
      (Contractor.column_names.include?("BusinessLicenseClass") && Contractor.where(BusinessLicenseClass: keys).exists?) ||
      Electric.where(License_Class: keys).or(Electric.where(License_Class_Two: keys)).exists? ||
      (Electric.column_names.include?("Business_License_Class") && Electric.where(Business_License_Class: keys).exists?) ||
      Plumbing.where(Plumber_License_Type: keys).exists?
  end

  def identity_locked_fields
    in_use? ? %w[code trade state slot] : []
  end
end
