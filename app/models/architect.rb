class Architect < ActiveRecord::Base

validates_uniqueness_of :id
  validates_uniqueness_of :LicenseNumber

  has_many :permits, foreign_key: "Architect_License", primary_key: "LicenseNumber", class_name: "Building"

  def self.search(search_by, search, number, page, sort)
    search_by = case search_by
                when "1", nil then "LicenseNumber"
                when "2" then "Firm"
                when "3" then "Name"
                else "LicenseNumber"
                end
    where("LicenseClass = ? AND #{search_by} LIKE ?", search, "%#{number}%").order(sort)
  end
end
