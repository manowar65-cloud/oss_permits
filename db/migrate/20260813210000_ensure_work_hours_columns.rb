class EnsureWorkHoursColumns < ActiveRecord::Migration[8.0]
  def change
    add_column :appsettings, :work_start_hour, :integer, default: 9 unless column_exists?(:appsettings, :work_start_hour)
    add_column :appsettings, :work_end_hour, :integer, default: 17 unless column_exists?(:appsettings, :work_end_hour)
    add_column :appsettings, :work_days, :string, default: "1,2,3,4,5" unless column_exists?(:appsettings, :work_days)
    add_column :appsettings, :slot_duration_minutes, :integer, default: 30 unless column_exists?(:appsettings, :slot_duration_minutes)

    add_column :users, :work_start_hour, :integer unless column_exists?(:users, :work_start_hour)
    add_column :users, :work_end_hour, :integer unless column_exists?(:users, :work_end_hour)
    add_column :users, :work_days, :string unless column_exists?(:users, :work_days)
    add_column :users, :slot_duration_minutes, :integer unless column_exists?(:users, :slot_duration_minutes)
  end
end
