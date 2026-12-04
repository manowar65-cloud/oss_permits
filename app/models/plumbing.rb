class Plumbing < ApplicationRecord
  include Workflowable
  include PullerRecordable

  validates :Parcel, :Permit, :Entry_Date, :Street_Name, presence: true
  before_validation :normalize_license_classes
  validates :Plumber_License_Type, presence: true, if: -> { self.Plumber_License_Number.present? }
  validate :plumber_license_type_is_catalog_code
  validates :Street_Number, presence: { message: "is required - please fill in" }, on: :create
  validates :created_by, presence: true, on: :create
  validates :signature, presence: true, on: :create
  validates_uniqueness_of :Permit
  validates :Fee, numericality: { greater_than: 0 }, if: :Approval

  has_many :inspections, -> { where(permitType: "Plumbing/Gas") }, foreign_key: "Permit", primary_key: "Permit", dependent: :destroy
  has_many :attachments, -> { where(attachable_type: "Plumbing/Gas") }, foreign_key: "attachable_id", dependent: :destroy
  has_many :documents, -> { where(Permit_Type: "Plumbing/Gas") }, foreign_key: "Permit", primary_key: "Permit", dependent: :destroy
  has_one :parcel, primary_key: "Parcel", foreign_key: "ACCOUNT_NO", class_name: "Assessor"
  has_one :building, foreign_key: "Permit", primary_key: "Building_Permit_Number"
  has_one :plumber, primary_key: [:Plumber_License_Number, :Plumber_License_Type], foreign_key: [:LicenseNumber, :LicenseClass], class_name: "Contractor"
  has_many :permitfixtures, foreign_key: "plumbing_id", dependent: :destroy
  accepts_nested_attributes_for :permitfixtures, allow_destroy: true, reject_if: :all_blank

  # Workflow associations
  has_many :status_histories, as: :trackable
  belongs_to :current_workflow, class_name: 'Workflow', optional: true
  has_many :payments, as: :paymentable, dependent: :destroy

  attr_accessor :skip_permitfixture_validation

  # Override to check for approval/issued status specific to plumbing permits
   def approved_or_issued?
     # Plumbing permits are approved/issued if Approval is true or Permit doesn't start with APP
     return true if self.Approval == true
     return true if self.Permit.present? && !self.Permit.start_with?('APP')
     false
   end

   def total_cost
     self[:total_cost] || 0
   end

   validate :at_least_one_permitfixture, on: :create, unless: :skip_permitfixture_validation

  def all_blank(attributes)
    return true if attributes[:_destroy] == "1"
    attributes.except("id", "_destroy", "plumbing_id").values.all?(&:blank?)
  end

  private

  def normalize_license_classes
    self.Plumber_License_Type = Licenseclass.normalize(self.Plumber_License_Type) if self.Plumber_License_Type.present?
  end

  def plumber_license_type_is_catalog_code
    value = self.Plumber_License_Type
    return if value.blank?
    return if Licenseclass.catalog_code?(value)

    errors.add(:Plumber_License_Type, "must be a catalog code (MP, JP, MG, JG)")
  end

  def at_least_one_permitfixture
    Rails.logger.debug "Permitfixtures before assignment: #{permitfixtures.inspect}"
    Rails.logger.debug "Permitfixtures attributes: #{attributes['permitfixtures_attributes'].inspect}" if attributes['permitfixtures_attributes']
    valid_fixtures = permitfixtures.reject(&:marked_for_destruction?)
    Rails.logger.debug "Valid fixtures after rejection: #{valid_fixtures.inspect}"
    if valid_fixtures.empty?
      errors.add(:base, "Permitfixtures plumbing must exist")
    elsif valid_fixtures.any? { |pf| pf.invalid? }
      valid_fixtures.each do |pf|
        errors.add(:base, "Permitfixture validation failed for #{pf.plumbing_fixture_id}: #{pf.errors.full_messages.join(', ')}") if pf.invalid?
      end
    end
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
end