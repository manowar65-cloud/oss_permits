# app/models/ticket.rb
class Ticket < ApplicationRecord
  # acts_as_reportable # Verify gem compatibility or remove if unused

  has_many :payments, as: :paymentable, dependent: :destroy

  has_many :inspections, -> { where(permitType: "Ticket") }, foreign_key: "Permit", primary_key: "Permit", dependent: :destroy
  has_many :documents, -> { where(Permit_Type: "Ticket") }, foreign_key: "Permit", primary_key: "Permit", dependent: :destroy
  belongs_to :parcel, foreign_key: "Parcel", class_name: "Assessor", primary_key: "ACCOUNT_NO"
  has_many :attachments, -> { where(attachable_type: "Ticket") }, foreign_key: "attachable_id", dependent: :destroy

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
    sort_column = valid_columns.include?(sort2.to_s.split.first) ? sort2.to_s.split.first : "Entry_Date"
    html_sort = valid_columns.include?(sort.to_s.split.first) ? sort : "Entry_Date ASC"
    if type == "PDF" || type == "CSV"
      query.order(Arel.sql("#{sort_column} ASC"))
    else
      query.order(Arel.sql(html_sort.to_s))
    end
  end
end