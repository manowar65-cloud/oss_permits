class Report < ActiveRecord::Base
  
 
 
  def self.search(from,to,type,search_by,search,sort)
      


    case type
    when "1" then csv_data = Electric.report_table(:all,   :conditions => ["#{search_by} like ? and Entry_Date between ? and ?","%#{search}%","#{from}","#{to}"],  :order => sort, :only => [:Parcel, :Permit, :Street_Name, :Owner, :Description,:Entry_Date,:Payment_Date,:Check_Number,:Fee]).to_csv
    when "2" then csv_data = Building.report_table(:all,   :conditions => ["#{search_by} like ? and Entry_Date between ? and ?","%#{search}%","#{from}","#{to}"],  :order => sort, :only => [:Parcel, :Permit, :Street_Name, :Owner, :Description,:Entry_Date,:Payment_Date,:Check_Number,:Fee]).to_csv
    when "3" then csv_data = Plumbing.report_table(:all,   :conditions => ["#{search_by} like ? and Entry_Date between ? and ?","%#{search}%","#{from}","#{to}"],  :order => sort, :only => [:Parcel, :Permit, :Street_Name, :Owner, :Description,:Entry_Date,:Payment_Date,:Check_Number,:Fee]).to_csv
    when "4" then csv_data = Cofo.report_table(:all, :conditions =>     ["#{search_by} like ? and EntryDate between ? and ?","%#{search}%","#{from}","#{to}"], :order => sort,:except => [:id]).to_csv
    when "5" then csv_data = Inspection.report_table(:all, :conditions =>     ["#{search_by} like ? and ApptStart between ? and ?","%#{search}%","#{from}","#{to}"], :order => sort,:except => [:id, :ReminderMinutes,:AddedToOutlook]).to_csv
    when "6" then csv_data = Miscreceipt.report_table(:all, :conditions =>     ["#{search_by} like ? and Entry_Date between ? and ?","%#{search}%","#{from}","#{to}"], :order => sort, :only => [:Permit, :Sgtreet_Number,:Street_Name, :Name, :Description,:Entry_Date,:Payment_Date,:Check_Number,:Fee]).to_csv
    end
    case type
    when "1" then report = Electric.find(:all,   :conditions => ["#{search_by} like ? and Entry_Date between ? and ?","%#{search}%","#{from}","#{to}"],  :order => sort)
    when "2" then report = Building.find(:all,   :conditions => ["#{search_by} like ? and Entry_Date between ? and ?","%#{search}%","#{from}","#{to}"],  :order => sort)
    when "3" then report = Plumbing.find(:all,   :conditions => ["#{search_by} like ? and Entry_Date between ? and ?","%#{search}%","#{from}","#{to}"],  :order => sort)
    when "6" then report = Miscreceipt.find(:all, :conditions =>     ["#{search_by} like ? and Entry_Date between ? and ?","%#{search}%","#{from}","#{to}"], :order => sort)

    
     end

     if report

     total= report.sum(&:Fee)
     csv_data += CSV.generate do |csv|
     csv << ['','','','','','','','','------------------']
     csv << ['','','','','','','Total','', total.to_f ]
      end
   end
  return csv_data
  end

 
  end

 

