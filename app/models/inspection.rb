class Inspection < ActiveRecord::Base
  include Workflowable

  geocoded_by :address
  after_validation :safe_geocode, unless: -> { Rails.env.test? }

  def address
    appsetting = Appsetting.first
    city = appsetting&.city.presence || appsetting&.CityName.presence
    state = appsetting&.state.presence
    local = "#{street_number} #{appt_location}".strip
    return local if city.blank? && state.blank?

    city_state = [city, state].compact_blank.join(", ")
    zip = appsetting&.zip_code.present? ? " #{appsetting.zip_code}" : ""
    "#{local}, #{city_state}#{zip}"
  end

  def appt_location
    self[:ApptLocation]
  end

  def street_number
    self[:Street_Number]
  end

  # Check if coordinates are valid
  def coordinates_valid?
    latitude.present? && longitude.present? && latitude != 0 && longitude != 0
  end

  # Geocode the inspection if coordinates are missing
  def geocode_if_needed
    safe_geocode unless coordinates_valid?
  end

  # Safe geocoding that handles errors
  def safe_geocode
    begin
      geocode if address.present? && !coordinates_valid?
    rescue => e
      Rails.logger.warn "Geocoding failed for inspection #{id}: #{e.message}"
    end
  end

  # Override workflow methods for inspections since they don't have all permit fields
  def due_date
    nil
  end

  def assigned_to
    nil
  end

  def priority
    'normal'
  end

  def user_id
    nil
  end

  validates :Permit, :permitType, :PermitDescription, :InspectionType, :ApptLocation, :Street_Number, presence: true
  # belongs_to :user
  belongs_to :electric_permit, foreign_key: "Permit", primary_key: "Permit", class_name: "Electric" , optional: true
  belongs_to :building_permit, foreign_key: "Permit", primary_key: "Permit", class_name: "Building" , optional: true
  belongs_to :plumbing_permit, foreign_key: "Permit", primary_key: "Permit", class_name: "Plumbing" , optional: true
  belongs_to :ticket, foreign_key: "Permit", primary_key: "Permit", class_name: "Ticket" , optional: true
  has_many :attachments, -> { where(attachable_type: "Inspection") }, foreign_key: "attachable_id", dependent: :destroy
  has_many :inspectiontypes
  belongs_to :parcel, foreign_key: "Parcel", class_name: "Assessor", optional: true

  # Custom date format for Inspection to match ApptStart (YYYY-MM-DD HH:MM:SS.mmm)
  Date::DATE_FORMATS[:inspection] = "%Y-%m-%d %H:%M:%S.%L"

  def self.search(type, search_by_param, search, page, sort)
    search_by = case search_by_param
                when "1" then "ApptStart"
                when "2" then "Parcel"
                when "3" then "ApptLocation"
                when "4" then "Permit"
                when "5" then "PermitDescription"
                when "6" then "Pass"
                when "7" then "Fail"
                else "ApptLocation"
                end

    if search_by_param == "1" && search.present?
      # Handle date search for ApptStart
      begin
        search_date = Date.parse(search)
        query = where("ApptStart IS NOT NULL AND DATE(ApptStart) = ? AND Inspector = ?", search_date, type)
      rescue ArgumentError
        # If date parsing fails, fall back to original LIKE search
        query = where(["ApptStart IS NOT NULL AND #{search_by} LIKE ? AND Inspector = ?", "%#{search}%", type])
      end
    else
      query = where(["ApptStart IS NOT NULL AND #{search_by} LIKE ? AND Inspector = ?", "%#{search}%", type])
    end

    if sort == "appt_start" || sort == "ApptStart"
      query.order("ApptStart ASC") # MariaDB-compatible sorting
    else
      query.order(sort)
    end
  end

  def self.per_page
    20
  end
end