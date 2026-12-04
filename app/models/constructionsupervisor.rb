class Constructionsupervisor < ActiveRecord::Base


validates_uniqueness_of :id
validates_uniqueness_of :LicenseNumber

has_many :contractor_permits, :foreign_key => "Constractor_License" , :primary_key => "LicenseNumber" , :class_name => "Building"
has_many :generalcontractor_permits, :foreign_key => "General_Contractor" , :primary_key => "LicenseNumber" , :class_name => "Building"


def self.search(search_by, search, number, page, sort)
  if  !search_by
   search_by="LicenseNumber"

  else

  search_by = case search_by
  when "1" then "LicenseNumber"
  when "2" then "Firm"
  when "3" then "Name"

  end
  end
  paginate :per_page => 30, :page => page,
           :conditions => ["LicenseClass = '#{search}' and  #{search_by} like '%%#{number}%%'"],
           :order => sort

  end

end
