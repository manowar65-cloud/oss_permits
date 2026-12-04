class AddWorkHoursToAppsettingsAndUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :appsettings, :work_start_hour, :integer, default: 9
    add_column :appsettings, :work_end_hour, :integer, default: 17
    add_column :appsettings, :work_days, :string, default: "1,2,3,4,5"  # Monday-Friday (1-5)
    add_column :appsettings, :slot_duration_minutes, :integer, default: 30

    add_column :users, :work_start_hour, :integer
    add_column :users, :work_end_hour, :integer
    add_column :users, :work_days, :string
    add_column :users, :slot_duration_minutes, :integer
  end
end