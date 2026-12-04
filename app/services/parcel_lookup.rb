# Finds an assessor ACCOUNT_NO from a house number and street name.
class ParcelLookup
  SUFFIXES = {
    "STREET" => "ST", "DRIVE" => "DR", "ROAD" => "RD", "AVENUE" => "AVE",
    "LANE" => "LN", "COURT" => "CT", "PLACE" => "PL", "BOULEVARD" => "BLVD",
    "TERRACE" => "TER", "CIRCLE" => "CIR", "PARKWAY" => "PKWY", "SQUARE" => "SQ"
  }.freeze

  def self.normalize_street(name)
    n = name.to_s.upcase.gsub(/[.,]/, "").gsub(/\s+/, " ").strip
    SUFFIXES.each { |long, short| n = n.sub(/ #{Regexp.escape(long)}\z/, " #{short}") }
    n
  end

  def self.account_no(street_number:, street:, unit: nil)
    number = street_number.to_i
    want = normalize_street(street)
    return if number <= 0 || want.blank?

    rows = Assessor.where("CAST(TRIM(STREET_NUMBER) AS UNSIGNED) = ?", number).to_a
    rows.select! { |row| normalize_street(row.STREET_NAME) == want }
    return if rows.empty?

    if unit.present? && unit.to_i != 0
      by_unit = rows.select { |row| row.CONDO_UNIT.to_s.strip.to_i == unit.to_i }
      rows = by_unit if by_unit.one?
    end

    accounts = rows.map { |row| row.ACCOUNT_NO.to_s.strip }.uniq
    accounts.one? ? accounts.first : nil
  end
end
