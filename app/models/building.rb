class Building < ApplicationRecord
  include Workflowable
  include PullerRecordable
  attr_accessor :License_Class

  # acts_as_reportable # Verify gem compatibility or remove if unused

  validates :Parcel, :Permit, :Entry_Date, :Street_Name, :Owner, presence: true
  before_validation :default_construction_supervisor_class
  validates :created_by, presence: true, on: :create
  validates :Street_Number, presence: { message: "is required - please fill in" }, on: :create
  validates :signature, presence: true, on: :create
  validates_uniqueness_of :Permit

  has_one :parcel, foreign_key: "ACCOUNT_NO", primary_key: "Parcel", class_name: "Assessor"
  has_one :constructionsupervisor, -> { where(LicenseClass: Licenseclass.match_keys("CS")) }, primary_key: "Contractor_License", foreign_key: "LicenseNumber", class_name: "Contractor"
  has_one :generalcontractor, -> { where(LicenseClass: Licenseclass.match_keys("CS")) }, foreign_key: "LicenseNumber", primary_key: "General_Contractor", class_name: "Contractor"
  has_one :architect, -> { where(LicenseClass: Licenseclass.match_keys("AR")) }, foreign_key: "LicenseNumber", primary_key: "Architect_License", class_name: "Contractor"
  has_one :hic, -> { where(LicenseClass: Licenseclass.match_keys("HIC")) }, foreign_key: "LicenseNumber", primary_key: "HIC", class_name: "Contractor"
  has_one :engineer_one, -> { where(LicenseClass: Licenseclass.match_keys("PE")) }, foreign_key: "LicenseNumber", primary_key: "Engineer_One", class_name: "Contractor"
  has_one :engineer_two, -> { where(LicenseClass: Licenseclass.match_keys("PE")) }, foreign_key: "LicenseNumber", primary_key: "Engineer_Two", class_name: "Contractor"
  has_one :engineer_three, -> { where(LicenseClass: Licenseclass.match_keys("PE")) }, foreign_key: "LicenseNumber", primary_key: "Engineer_Three", class_name: "Contractor"
  has_one :engineer_four, -> { where(LicenseClass: Licenseclass.match_keys("PE")) }, foreign_key: "LicenseNumber", primary_key: "Engineer_Four", class_name: "Contractor"
  has_one :engineer_five, -> { where(LicenseClass: Licenseclass.match_keys("PE")) }, foreign_key: "LicenseNumber", primary_key: "Engineer_Five", class_name: "Contractor"
  has_one :engineer_six, -> { where(LicenseClass: Licenseclass.match_keys("PE")) }, foreign_key: "LicenseNumber", primary_key: "Engineer_Six", class_name: "Contractor"
  has_many :inspections, -> { where(permitType: "Building") }, foreign_key: "Permit", primary_key: "Permit", dependent: :destroy
  has_many :attachments, -> { where(attachable_type: "Building") }, foreign_key: "attachable_id", dependent: :destroy
  has_many :documents, -> { where(Permit_Type: "Building") }, foreign_key: "Permit", primary_key: "Permit", dependent: :destroy
  has_many :electric_permits, foreign_key: "Building_Permit_Number", primary_key: "Permit", class_name: "Electric"
  has_many :plumbing_permits, foreign_key: "Building_Permit_Number", primary_key: "Permit", class_name: "Plumbing"
  has_many :cofos, foreign_key: "Permit", primary_key: "Permit", dependent: :destroy
  #has_many :cofos, -> { where(Type: "Building") }, foreign_key: "Permit", primary_key: "Permit", dependent: :destroy
  has_many :buildinggroups, dependent: :destroy
  has_many :payments, as: :paymentable, dependent: :destroy
  accepts_nested_attributes_for :buildinggroups, reject_if: ->(a) { a[:usegroup_id].blank? }, allow_destroy: true

  # Workflow associations
  has_many :status_histories, as: :trackable
  belongs_to :current_workflow, class_name: 'Workflow', optional: true

  # Override to check for approval/issued status specific to building permits
   def approved_or_issued?
     # Building permits are approved/issued if Approval is true or Permit doesn't start with APP
     return true if self.Approval == true
     return true if self.Permit.present? && !self.Permit.start_with?('APP')
     false
   end

   def total_cost
     self[:total_cost] || 0
   end

   def self.search(from, to, type, search_by, search, search_by2, search2, search3, page, sort, sort2)
    search_by = search_by.underscore if search_by.present?
    search_by2 = search_by2.underscore if search_by2.present?
    sort = sort.underscore if sort.present?
    sort2 = sort2.underscore if sort2.present?

    # Validate search_by to prevent SQL injection
    valid_columns = column_names.map(&:underscore)
    search_by = valid_columns.include?(search_by) ? search_by : 'entry_date'
    search_by2 = valid_columns.include?(search_by2) ? search_by2 : 'entry_date'

    # Parse dates safely
    from_date = from.present? ? Date.parse(from) : nil
    to_date = to.present? ? Date.parse(to) : nil

    search_conditions = case
    when search.present? && search2.blank? && search3.blank? && from_date && to_date
      [Arel.sql("LOWER(#{search_by}) LIKE ? AND Entry_Date BETWEEN ? AND ?"), "%#{search.downcase}%", from_date, to_date]
    when search.present? && search2.blank? && search3.blank? && !from_date && !to_date
      [Arel.sql("LOWER(#{search_by}) LIKE ?"), "%#{search.downcase}%"]
    when search.present? && search2.present? && search3.blank? && from_date && to_date
      [Arel.sql("LOWER(#{search_by}) LIKE ? AND LOWER(#{search_by2}) LIKE ? AND Entry_Date BETWEEN ? AND ?"), "%#{search.downcase}%", "%#{search2.downcase}%", from_date, to_date]
    when search.present? && search2.present? && search3.blank? && !from_date && !to_date
      [Arel.sql("LOWER(#{search_by}) LIKE ? AND LOWER(#{search_by2}) LIKE ?"), "%#{search.downcase}%", "%#{search2.downcase}%"]
    when search.present? && search2.present? && search3.present? && from_date && to_date
      [Arel.sql("LOWER(#{search_by}) LIKE ? AND LOWER(#{search_by2}) LIKE ? AND Unit = ? AND Entry_Date BETWEEN ? AND ?"), "%#{search.downcase}%", "%#{search2.downcase}%", search3, from_date, to_date]
    when search.present? && search2.present? && search3.present? && !from_date && !to_date
      [Arel.sql("LOWER(#{search_by}) LIKE ? AND LOWER(#{search_by2}) LIKE ? AND Unit = ?"), "%#{search.downcase}%", "%#{search2.downcase}%", search3]
    when search.blank? && search2.blank? && search3.blank? && from_date && to_date
      [Arel.sql("Entry_Date BETWEEN ? AND ?"), from_date, to_date]
    else
      []
    end

    query = search_conditions.empty? ? all : where(search_conditions)
    
    if type == "PDF" || type == "CSV"
      # Validate sort2 to prevent SQL injection
      sort2 = "Entry_Date ASC" unless Building.column_names.include?(sort2.to_s.split.first)
      query.order(sort2)
    else
      # Validate sort to prevent SQL injection
      sort = "Entry_Date" unless Building.column_names.include?(sort.to_s.split.first) || sort.blank?
      query.order(sort)
    end
  end

  private

  def default_construction_supervisor_class
    return if self.Contractor_License.blank?

    self.License_Class = "CS" if self.License_Class.blank?
  end
end