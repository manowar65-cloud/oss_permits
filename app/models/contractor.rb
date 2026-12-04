class Contractor < ActiveRecord::Base
  # Include default devise modules for contractors with online access
  devise :database_authenticatable, :registerable, :recoverable, :rememberable, :validatable,
         :timeoutable, :trackable, :lockable

  #acts_as_reportable

  validates_uniqueness_of :id
  before_validation :normalize_license_classes
  validates :LicenseClass, presence: true
  validate :license_class_is_catalog_code
  validates :BusinessLicenseClass, presence: true, if: -> { self.BusinessLicenseNumber.present? }
  validates_uniqueness_of :LicenseNumber, case_sensitive: false, scope: :LicenseClass

  # Only validate email presence for contractors with online access
  validates :Email, presence: true, uniqueness: { case_sensitive: false },
            format: { with: /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/, message: "Invalid email" },
            if: :online_access?

  # Override Devise email validation to only apply to online contractors
  def email_required?
    online_access?
  end

  def will_save_change_to_email?
    online_access? && will_save_change_to_attribute?(:Email)
  end

  # Check if contractor has online access
  def online_access?
    self.Online_Access == true || self.Online_Access == 1
  end

  def contractor?
    true
  end

  def admin?
    false
  end

  def inspector?
    false
  end

  def manager?
    false
  end

  def pulls_electric?
    pulls_permit_trades?("Electric")
  end

  def pulls_plumbing?
    pulls_permit_trades?("Plumbing", "Gas")
  end

  def pulls_building?
    pulls_permit_trades?("Building")
  end

  def pulls_permit_trades?(*trades)
    names = trades.flatten.map(&:to_s).reject(&:blank?)
    return false if names.empty?

    klass = Licenseclass.normalize(self.LicenseClass).to_s.upcase
    keys = Licenseclass.keys_for_trades(*names).map { |key| key.to_s.upcase }
    return true if klass.present? && keys.include?(klass)

    type = self.LicenseType.to_s
    return true if names.include?(type) || (names.intersect?(%w[Plumbing Gas]) && type == "Plumbing/Gas")

    raw = self.LicenseClass.to_s.upcase
    fallback = {
      "Electric" => %w[A AA E EE JR MR C D B MASTER ELECTRICIAN JOURNEYMAN ELECTRICIAN ELECTRIC],
      "Plumbing" => %w[MP JP MASTER PLUMBER JOURNEYMAN PLUMBER],
      "Gas" => %w[MG JG MASTER GAS FITTER JOURNEYMAN GAS FITTER MASTER GASFITTER],
      "Building" => %w[CS HIC AR PE CONSTRUCTION SUPERVISOR]
    }
    names.any? { |name| Array(fallback[name]).include?(klass) || Array(fallback[name]).include?(raw) }
  end

  # Override Devise password validation
  def password_required?
    online_access? && (new_record? || password.present?)
  end

  # Devise field mappings for Contractor model
  # Map Devise's expected 'email' to Contractor's 'Email' field
  def email
    self.Email
  end

  def email=(value)
    self.Email = value
  end

  # Ensure other Devise methods work with our field names
  def email_was
    self.Email_was rescue self.Email
  end

  def email_changed?
    self.Email_changed? rescue false
  end

  # Override column_for_attribute to handle email -> Email mapping for Devise compatibility
  def self.column_for_attribute(name)
    if name.to_s == 'email'
      super(:Email)
    else
      super
    end
  end

  # Override Devise authentication to only allow online contractors
  def self.find_for_database_authentication(warden_conditions)
    conditions = warden_conditions.dup
    email = conditions.delete(:email)
    # Try case-insensitive email lookup
    contractor = find_by('LOWER(Email) = LOWER(?)', email) if email.present?
    contractor if contractor&.online_access?
  end

  # Always class + number (E 28939 or A1 12345). Names like "Master Electrician" map to A.
  def normalize_license_classes
    self.LicenseClass = Licenseclass.normalize(self.LicenseClass) if self.LicenseClass.present?
    if respond_to?(:BusinessLicenseClass=) && self.BusinessLicenseClass.present?
      self.BusinessLicenseClass = Licenseclass.normalize(self.BusinessLicenseClass)
    end
  end

  def license_class_is_catalog_code
    return if self.LicenseClass.blank?
    return if Licenseclass.catalog_code?(self.LicenseClass)

    errors.add(:LicenseClass, "must be a catalog code (A, E, MP, CS, …)")
  end

  def self.find_for_permit_lookup(license_number, license_class = nil)
    number = license_number.to_s.strip
    return nil if number.blank? || license_class.to_s.strip.blank?

    keys = Licenseclass.match_keys(license_class)
    found = where("LOWER(LicenseNumber) = ?", number.downcase).where(LicenseClass: keys).first
    return found if found

    digits = number.sub(/\A0+/, "")
    if digits.match?(/\A\d+\z/)
      found = where("TRIM(LEADING '0' FROM LicenseNumber) = ?", digits).where(LicenseClass: keys).first
      return found if found
    end

    if column_names.include?("BusinessLicenseNumber")
      where("LOWER(IFNULL(BusinessLicenseNumber,'')) = ?", number.downcase)
        .where(BusinessLicenseClass: keys).first
    end
  end

has_many :firm_permits, :foreign_key => :License_Number, :primary_key => :LicenseNumber, :class_name => "Electric"
has_many :licensee_permits, :foreign_key => :License_Number_Two, :primary_key => :LicenseNumber, :class_name => "Electric"
has_many :plumber_permits, :foreign_key => :Plumber_License_Number, :primary_key => :LicenseNumber, :class_name => "Plumbing"
has_many :contractor_permits,:primary_key => "LicenseNumber", :foreign_key => "Contractor_License", :class_name => "Building"
has_many :general_contractor_permits, :primary_key => "LicenseNumber",:foreign_key => "General_Contractor" , :class_name => "Building"
has_many :architect_permits,:primary_key => "LicenseNumber",:foreign_key => "Architect_License", :class_name => "Building"
has_many :hic, :primary_key => "LicenseNumber",:foreign_key => "HIC", :class_name => "Building"
has_many  :engineer_one_permits, :primary_key => "LicenseNumber",:foreign_key => "Engineer_One", :class_name => "Building"
has_many  :engineer_two_permits, :primary_key => "LicenseNumber",:foreign_key => "Engineer_Two", :class_name => "Building"
has_many  :engineer_three_permits, :primary_key => "LicenseNumber",:foreign_key => "Engineer_Three", :class_name => "Building"
has_many  :engineer_four_permits, :primary_key => "LicenseNumber",:foreign_key => "Engineer_Four", :class_name => "Building"
has_many  :engineer_five_permits, :primary_key => "LicenseNumber",:foreign_key => "Engineer_Five", :class_name => "Building"
has_many  :engineer_six_permits, :primary_key => "LicenseNumber",:foreign_key => "Engineer_Six", :class_name => "Building"


  PERMIT_TRADES = {
    "applicant" => %w[Electric],
    "licensee" => %w[Electric],
    "business" => %w[Electric],
    "plumber" => %w[Plumbing Gas],
    "building" => %w[Building]
  }.freeze

  def self.trades_for_permit(slot: nil, trade: nil)
    explicit = Array(trade).flatten.map(&:to_s).reject(&:blank?)
    return explicit if explicit.any?

    PERMIT_TRADES[slot.to_s] || []
  end

  def self.for_permit_trades(trades)
    names = Array(trades).flatten.map(&:to_s).reject(&:blank?)
    return all if names.empty?

    keys = Licenseclass.keys_for_trades(names)
    clauses = []
    binds = []
    if keys.any?
      clauses << "LicenseClass IN (?)"
      binds << keys
    end
    if column_names.include?("LicenseType")
      clauses << "LicenseType IN (?)"
      binds << names
    end
    if column_names.include?("BusinessLicenseClass") && keys.any?
      clauses << "BusinessLicenseClass IN (?)"
      binds << keys
    end
    return all if clauses.empty?

    where(clauses.join(" OR "), *binds)
  end

   def self.search(license_class, search_by, search_value, sort, trades: nil)
     query = for_permit_trades(trades)

     # Map search_by parameter to actual column names
     search_field = case search_by
                   when "1" then "LicenseNumber"
                   when "2" then "Firm"
                   when "3" then "Name"
                   when "4" then "Email"
                   else "LicenseNumber" # Default to LicenseNumber if no search_by specified
                   end

      # Apply license class filter if provided
      if license_class.present?
        keys = Licenseclass.match_keys(license_class)
        query = query.where(LicenseClass: keys.presence || [license_class])
      end

     # Apply search value filter if provided
     if search_value.present?
       query = query.where("LOWER(#{search_field}) LIKE ?", "%#{search_value.downcase}%")
     end

     # Validate sort to prevent SQL injection
     sort = "LicenseNumber ASC" unless column_names.include?(sort.to_s.split.first)
     query.order(sort)
   end
 
end
