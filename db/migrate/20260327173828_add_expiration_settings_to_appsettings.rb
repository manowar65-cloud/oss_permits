class AddExpirationSettingsToAppsettings < ActiveRecord::Migration[8.0]
  def change
    add_column :appsettings, :PaymentExpirationDays, :integer, default: 30
    add_column :appsettings, :ActivityWindowDays, :integer, default: 60
  end
end
