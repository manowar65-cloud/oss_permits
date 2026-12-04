namespace :data do
  desc "Backup, then fill blank CI Parcel from assessor street + number"
  task fill_ci_parcels: :environment do
    dry = ENV["DRY"] == "1"
    unless dry || ENV["SKIP_BACKUP"] == "1"
      script = Rails.root.join("bin/backup-database")
      abort "backup failed" unless system(script.to_s)
    end

    filled = 0
    missed = 0
    Certinspection.where(Parcel: nil).find_each do |ci|
      account = ParcelLookup.account_no(street_number: ci.Street_Number, street: ci.Street_Name, unit: ci.Unit)
      if account.blank?
        missed += 1
        next
      end
      ci.update_columns(Parcel: account) unless dry
      filled += 1
    end
    puts "CI parcels #{dry ? "would_fill" : "filled"}=#{filled} unmatched=#{missed}"
  end
end

