class Engineer < ActiveRecord::Base


validates_uniqueness_of :id
validates_uniqueness_of :LicenseNumber

has_many :engineer_one_permits, :foreign_key => "Engineer_One" , :primary_key => "LicenseNumber" , :class_name => "Building"
has_many :engineer_two_permits, :foreign_key => "Engineer_Two" , :primary_key => "LicenseNumber" , :class_name => "Building"
has_many :engineer_three_permits, :foreign_key => "Engineer_Three" , :primary_key => "LicenseNumber" , :class_name => "Building"
has_many :engineer_four_permits, :foreign_key => "Engineer_Four" , :primary_key => "LicenseNumber" , :class_name => "Building"
has_many :engineer_five_permits, :foreign_key => "Engineer_Five" , :primary_key => "LicenseNumber" , :class_name => "Building"
has_many :engineer_six_permits, :foreign_key => "Engineer_Six" , :primary_key => "LicenseNumber" , :class_name => "Building"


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
