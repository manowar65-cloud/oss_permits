# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the rake db:seed (or created alongside the db with db:setup).
#
# Examples:
#
#   cities = City.create([{ :name => 'Chicago' }, { :name => 'Copenhagen' }])
#   Mayor.create(:name => 'Daley', :city => cities.first)
email = ENV["ADMIN_EMAIL"].to_s.strip
password = ENV["ADMIN_PASSWORD"].to_s
if email.present? && password.present?
  admin = User.new(
    email: email,
    password: password,
    password_confirmation: password,
    name: ENV.fetch("ADMIN_NAME", "Administrator"),
    title: "Administrator",
    admin: 1,
    roles: ["admin"]
  )
  admin.save!
  puts "Created admin #{email}"
else
  puts "No admin created. Set ADMIN_EMAIL and ADMIN_PASSWORD, then run db:seed again."
end

city_name = ENV.fetch("CITY_NAME", "Your City")
setting = Appsetting.first_or_create!(CityName: city_name)
setting.CityName = city_name if setting.CityName.blank?
setting.city = setting.city.presence || city_name
setting.state = setting.state.presence || ENV.fetch("CITY_STATE", "MA")
setting.zip_code = setting.zip_code.presence || ENV["CITY_ZIP"].presence
setting.save!

puts "Seeding license classes..."
Licenseclass.seed_catalog!

puts "Seeding lookup tables..."
[
  ["Licensetype", :Name, %w[Building Electric Plumbing Gas]],
  ["Permittype", :Name, %w[Building Electric Plumbing Gas]],
  ["Department", :Department, %w[Building Electric Plumbing Gas]],
  ["InspectionType", :Type, %w[Rough Final Temp Service Foundation Insulation]],
  ["Cotype", :CoType, ["Final", "Temporary", "Partial"]],
  ["Constructiontype", :Name, %w[1A 1B 2A 2B 3A 3B 4 5A 5B]],
  ["Usegroup", :usegroup, ["R-1", "R-2", "R-3", "R-4", "R-5", "A-2", "B", "E", "M", "S-1", "U", "1 & 2 Family"]],
  ["Doctype", :Document, ["General letter", "Denial", "Insurance request"]]
].each do |model_name, column, values|
  model = model_name.constantize
  values.each do |value|
    model.find_or_create_by!(column => value)
  end
end

permit_numbers = Permitnumber.find_or_initialize_by(id: 1)
if permit_numbers.new_record?
  permit_numbers.appnumber = 1
  permit_numbers.ticketnumber = 1
  permit_numbers.buildingnumber = 1
  permit_numbers.electricnumber = 1
  permit_numbers.plumbingnumber = 1
  permit_numbers.gasnumber = 1
  permit_numbers.cinumber = 1
  permit_numbers.conumber = 1
  permit_numbers.utilnumber = 1
  permit_numbers.year = Date.current.strftime("%y")
  permit_numbers.save!
end

# Seed Violation Fees
puts "Seeding Violation Fees..."
ViolationFee.find_or_create_by!(issue_name: 'Work with no permits.') do |vf|
  vf.first_offense_fee = 100
  vf.recurrence = 'daily'
  vf.recurrence_fee = 50
  vf.max_daily_fee = 500
  vf.effective_date = Date.today
  vf.is_active = true
end

ViolationFee.find_or_create_by!(issue_name: 'Work during off hours.') do |vf|
  vf.first_offense_fee = 250
  vf.recurrence = 'monthly'
  vf.recurrence_fee = 100
  vf.max_monthly_fee = 1000
  vf.effective_date = Date.today
  vf.is_active = true
end

ViolationFee.find_or_create_by!(issue_name: 'Automobile.') do |vf|
  vf.first_offense_fee = 50
  vf.recurrence = nil
  vf.effective_date = Date.today
  vf.is_active = true
end

ViolationFee.find_or_create_by!(issue_name: 'Fence.') do |vf|
  vf.first_offense_fee = 50
  vf.recurrence = nil
  vf.effective_date = Date.today
  vf.is_active = true
end

# Seed Reinspection Fees
puts "Seeding Reinspection Fees..."
ReinspectionFee.find_or_create_by!(inspection_type: 'Final', permit_type: 'All') do |rf|
  rf.base_fee = 50
  rf.second_fee = 100
  rf.third_fee = 200
  rf.is_active = true
end

ReinspectionFee.find_or_create_by!(inspection_type: 'Rough', permit_type: 'All') do |rf|
  rf.base_fee = 50
  rf.second_fee = 100
  rf.third_fee = 200
  rf.is_active = true
end

ReinspectionFee.find_or_create_by!(inspection_type: 'Temp', permit_type: 'All') do |rf|
  rf.base_fee = 25
  rf.second_fee = 50
  rf.third_fee = 100
  rf.is_active = true
end

ReinspectionFee.find_or_create_by!(inspection_type: 'Service', permit_type: 'All') do |rf|
  rf.base_fee = 50
  rf.second_fee = 100
  rf.third_fee = 200
  rf.is_active = true
end

# Seed Certificate Fees
puts "Seeding Certificate Fees..."
CertificateFee.find_or_create_by!(certificate_type: 'cofo') do |cf|
  cf.fee = 0
  cf.is_active = true
end

CertificateFee.find_or_create_by!(certificate_type: 'certinspection') do |cf|
  cf.fee = 0
  cf.is_active = true
end

puts "Seed complete!"