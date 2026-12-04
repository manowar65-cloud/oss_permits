# app/models/document.rb
class Document < ApplicationRecord
  include Workflowable


  belongs_to :building, foreign_key: "Permit", primary_key: "Permit", optional: true
  belongs_to :plumbing, foreign_key: "Permit", primary_key: "Permit", optional: true
  belongs_to :electric, foreign_key: "Permit", primary_key: "Permit", optional: true

  validates :Entry_Date, :Street_Name, :Owner, :Parcel, :DocType, :Street_Number, :Inspector, presence: true
  before_validation :default_final_flag

  private

  def default_final_flag
    self.Final = false if self.Final.nil?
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
    if type == "PDF" || type == "CSV"
      query.order(sort2.presence || 'Entry_Date ASC')
    else
      query.order(sort.presence || 'Entry_Date ASC') # Pagination handled in controller with Pagy
    end
  end
end