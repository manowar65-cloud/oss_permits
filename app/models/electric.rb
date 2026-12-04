# app/models/electric.rb
class Electric < ApplicationRecord
  include Workflowable
  include PullerRecordable

  validates :Parcel, :Permit, :Entry_Date, :Street_Name, :Owner, presence: true
  before_validation :normalize_license_classes
  validates :License_Class, presence: true, if: -> { self.License_Number.present? }
  validates :License_Class_Two, presence: true, if: -> { self.License_Number_Two.present? }
  validates :Business_License_Class, presence: true, if: -> {
    self.class.column_names.include?("Business_License_Number") && self.Business_License_Number.present?
  }
  validate :license_classes_are_catalog_codes
  validates :created_by, presence: true, on: :create
  validates :Street_Number, presence: { message: "is required - please fill in" }, on: :create
  validates :signature, presence: true, on: :create
  validates_uniqueness_of :Permit

  has_one :firm, primary_key: [:License_Number, :License_Class], foreign_key: [:LicenseNumber, :LicenseClass], class_name: "Contractor"
  has_one :licensee, primary_key: [:License_Number_Two, :License_Class_Two], foreign_key: [:LicenseNumber, :LicenseClass], class_name: "Contractor"
  has_many :inspections, -> { where(permitType: "Electric") }, foreign_key: "Permit", primary_key: "Permit", dependent: :destroy
  has_many :attachments, -> { where(attachable_type: "Electric") }, foreign_key: "attachable_id", dependent: :destroy
  has_many :documents, -> { where(Permit_Type: "Electric") }, foreign_key: "Permit", primary_key: "Permit", dependent: :destroy
  has_one :parcel, primary_key: "Parcel", foreign_key: "ACCOUNT_NO", class_name: "Assessor"
  has_one :building, foreign_key: "Permit", primary_key: "Building_Permit_Number"

  # Workflow associations
  has_many :status_histories, as: :trackable
  belongs_to :current_workflow, class_name: 'Workflow', optional: true
  has_many :payments, as: :paymentable, dependent: :destroy

  # Override to check for approval/issued status specific to electric permits
   def approved_or_issued?
     # Electric permits are approved/issued if Approval is true or Permit doesn't start with APP
     return true if self.Approval == true
     return true if self.Permit.present? && !self.Permit.start_with?('APP')
     false
   end

   def total_cost
     self[:total_cost] || 0
   end

    def self.search(from, to, type, search_by, search, search_by2, search2, search3, page, sort, sort2)
    # Validate search_by to prevent SQL injection
    valid_columns = column_names
    search_by = valid_columns.include?(search_by) ? search_by : 'Entry_Date'
    search_by2 = valid_columns.include?(search_by2) ? search_by2 : 'Entry_Date'

    search_conditions = case
    when search.present? && search2.blank? && search3.blank? && from.present? && to.present?
      [Arel.sql("#{search_by} LIKE ? AND Entry_Date BETWEEN ? AND ?"), "%#{search}%", from, to]
    when search.present? && search2.blank? && search3.blank? && from.blank? && to.blank?
      [Arel.sql("#{search_by} LIKE ?"), "%#{search}%"]
    when search.present? && search2.present? && search3.blank? && from.present? && to.present?
      [Arel.sql("#{search_by} LIKE ? AND #{search_by2} LIKE ? AND Entry_Date BETWEEN ? AND ?"), "%#{search}%", "%#{search2}%", from, to]
    when search.present? && search2.present? && search3.blank? && from.blank? && to.blank?
      [Arel.sql("#{search_by} LIKE ? AND #{search_by2} LIKE ?"), "%#{search}%", "%#{search2}%"]
    when search.present? && search2.present? && search3.present? && from.present? && to.present?
      [Arel.sql("#{search_by} LIKE ? AND #{search_by2} LIKE ? AND Unit = ? AND Entry_Date BETWEEN ? AND ?"), "%#{search}%", "%#{search2}%", search3, from, to]
    when search.present? && search2.present? && search3.present? && from.blank? && to.blank?
      [Arel.sql("#{search_by} LIKE ? AND #{search_by2} LIKE ? AND Unit = ?"), "%#{search}%", "%#{search2}%", search3]
    when search.blank? && search2.blank? && search3.blank? && from.present? && to.present?
      [Arel.sql("Entry_Date BETWEEN ? AND ?"), from, to]
    else
      []
    end

    query = search_conditions.empty? ? all : where(search_conditions)
    sort_column = column_names.include?(sort2.to_s.split.first) ? sort2.to_s.split.first : "Entry_Date"
    html_sort = column_names.include?(sort.to_s.split.first) ? sort : "Entry_Date"
    if type == "PDF" || type == "CSV"
      query.order(Arel.sql("#{sort_column} ASC"))
    else
      query.order(Arel.sql(html_sort.to_s))
    end
  end

  private

  def normalize_license_classes
    self.License_Class = Licenseclass.normalize(self.License_Class) if self.License_Class.present?
    self.License_Class_Two = Licenseclass.normalize(self.License_Class_Two) if self.License_Class_Two.present?
    if respond_to?(:Business_License_Class=) && self.Business_License_Class.present?
      self.Business_License_Class = Licenseclass.normalize(self.Business_License_Class)
    end
  end

  def license_classes_are_catalog_codes
    {
      License_Class: self.License_Class,
      License_Class_Two: self.License_Class_Two,
      Business_License_Class: (self.Business_License_Class if respond_to?(:Business_License_Class))
    }.each do |attr, value|
      next if value.blank?
      next if value.to_s == "NoLicense"
      next if Licenseclass.catalog_code?(value)

      errors.add(attr, "must be a catalog code (A, E, C, D, …)")
    end
  end
end