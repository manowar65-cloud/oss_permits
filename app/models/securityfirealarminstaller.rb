class Securityfirealarminstaller < ActiveRecord::Base


validates_uniqueness_of :id
validates_uniqueness_of :LicenseNumber

has_many :permits, :foreign_key => "License_Number_Two" , :primary_key => "LicenseNumber" , :class_name => "Electric"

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
