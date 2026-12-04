# app/models/permit.rb
class Permit < ApplicationRecord
  include Workflowable

  validates :Permit, :EntryDate, :Address, :Owner, presence: true
  validates_uniqueness_of :Permit

  has_many :contractors, foreign_key: "LicenseNumber", primary_key: "LicenseNumber"
  has_many :inspections, foreign_key: "Permit", primary_key: "Permit"
  belongs_to :assessor, foreign_key: "ACCOUNT_NO", primary_key: "ACCOUNT_NO"
  has_many :electrics, foreign_key: "Permit", primary_key: "Permit"
  has_many :buildings, foreign_key: "Permit", primary_key: "Permit"
  has_many :plumbings, foreign_key: "Permit", primary_key: "Permit"

  def self.search(search_by, search, search_by2, search2, search3, page, sort)
    # Validate search_by to prevent SQL injection
    valid_columns = column_names
    search_by = valid_columns.include?(search_by) ? search_by : 'Permit'
    search_by2 = valid_columns.include?(search_by2) ? search_by2 : 'Permit'

    search_conditions = case
    when search.present? && search2.blank? && search3.blank?
      [Arel.sql("#{search_by} LIKE ?"), "%#{search}%"]
    when search.present? && search2.present? && search3.blank?
      [Arel.sql("#{search_by} LIKE ? AND #{search_by2} LIKE ?"), "%#{search}%", "%#{search2}%"]
    when search.present? && search2.present? && search3.present?
      [Arel.sql("#{search_by} LIKE ? AND #{search_by2} LIKE ? AND Unit = ?"), "%#{search}%", "%#{search2}%", search3]
    else
      []
    end
    query = search_conditions.empty? ? all : where(search_conditions)
    query.order(sort) # Pagination handled in controller with Pagy
  end

  # Check if permit has been approved/issued and cannot be edited
  def approved_or_issued?
    # Check for approval flag
    return true if respond_to?(:approval) && self.approval == true

    # Check if permit number doesn't start with 'APP' (indicating it's issued)
    return true if respond_to?(:Permit) && self.Permit.present? && !self.Permit.start_with?('APP')

    false
  end

  # Check if current user can edit this permit
  def can_be_edited_by?(user)
    return false if approved_or_issued?

    # Additional business logic can be added here
    # For example, check if user is the contractor who created it
    true
  end
end