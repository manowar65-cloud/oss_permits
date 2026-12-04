class Assessor < ApplicationRecord
  self.table_name = "BASE"
  self.primary_key = "ACCOUNT_NO"
  validates_uniqueness_of :ACCOUNT_NO

  has_many :buildings, foreign_key: "Parcel", primary_key: "ACCOUNT_NO"
  has_many :electrics, foreign_key: "Parcel", primary_key: "ACCOUNT_NO"
  has_many :plumbings, foreign_key: "Parcel", primary_key: "ACCOUNT_NO"
  has_many :inspections, foreign_key: "Parcel", primary_key: "ACCOUNT_NO"
  has_many :attachments, -> { where(attachable_type: "Parcel") }, foreign_key: "attachable_id"
  has_many :documents, foreign_key: "Parcel", primary_key: "ACCOUNT_NO"
  has_many :tickets, foreign_key: "Parcel", primary_key: "ACCOUNT_NO"
  has_many :certinspections, foreign_key: "Parcel", primary_key: "ACCOUNT_NO"

  def notes_line
    [self.NOTE_1, self.NOTE_2, self.NOTE_3, self.NOTE_4].compact_blank.join(" ")
  end

  def owner_line
    [self.OWNER_NAME_1, self.OWNER_NAME_2, self.OWNER_NAME_3].compact_blank.join(" ")
  end

  def mailing_street
    number_and_name = [self.MAILING_STREET_NUMBER, self.MAILING_STREET_NAME].compact_blank.join(" ")
    extra = [self.MAILING_ADDRESS_1, self.MAILING_ADDRESS_2].compact_blank.join(" ")
    [number_and_name, extra].compact_blank.join(", ")
  end

  def mailing_line
    city_state = [self.CITY, self.STATE_OR_COUNTRY].compact_blank.join(", ")
    [mailing_street, city_state, self.ZIP_CODE].compact_blank.join(" ")
  end

  def apply_owner_mailing_to(record)
    record.Owner = owner_line if record.respond_to?(:Owner=) && owner_line.present?

    if record.respond_to?(:Owner_Street_Number=) && self.MAILING_STREET_NUMBER.present?
      record.Owner_Street_Number = self.MAILING_STREET_NUMBER
    end
    street = [self.MAILING_STREET_NAME, self.MAILING_ADDRESS_1, self.MAILING_ADDRESS_2].compact_blank.join(" ")
    record.Owner_Street = street if record.respond_to?(:Owner_Street=) && street.present?
    record.Owner_City = self.CITY if record.respond_to?(:Owner_City=) && self.CITY.present?
    record.Owner_State = self.STATE_OR_COUNTRY if record.respond_to?(:Owner_State=) && self.STATE_OR_COUNTRY.present?
    record.Owner_Zip = self.ZIP_CODE if record.respond_to?(:Owner_Zip=) && self.ZIP_CODE.present?
    record
  end

  def self.search(search, number, parcel, sort_column, sort_direction)
    query = all

    # Case-insensitive search for Street, Street_Number, and Parcel
    # Use TRIM to handle trailing spaces in database fields
    query = query.where("TRIM(STREET_NAME) LIKE ?", "%#{search&.downcase}%") if search.present?
    query = query.where("TRIM(STREET_NUMBER) LIKE ?", "%#{number&.downcase}%") if number.present?
    query = query.where("TRIM(ACCOUNT_NO) LIKE ?", "%#{parcel&.downcase}%") if parcel.present?

    # Safe sorting
    sort_column = sort_column&.downcase || "account_no"
    sort_direction = sort_direction&.downcase == "desc" ? "desc" : "asc"

    # Validate sort column to prevent SQL injection
    valid_columns = column_names.map(&:downcase)
    sort_column = "account_no" unless valid_columns.include?(sort_column)

    query.order(sort_column => sort_direction)
  end
end