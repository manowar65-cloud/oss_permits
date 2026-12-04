class AddAddressFieldsToAppsettings < ActiveRecord::Migration[8.0]
  def change
    add_column :appsettings, :address, :string
    add_column :appsettings, :city, :string
    add_column :appsettings, :state, :string
    add_column :appsettings, :zip_code, :string
  end
end
