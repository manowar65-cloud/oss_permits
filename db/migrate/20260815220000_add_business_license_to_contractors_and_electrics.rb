class AddBusinessLicenseToContractorsAndElectrics < ActiveRecord::Migration[8.0]
  def change
    add_column :contractors, :BusinessLicenseClass, :string, limit: 16 unless column_exists?(:contractors, :BusinessLicenseClass)
    add_column :contractors, :BusinessLicenseNumber, :string, limit: 50 unless column_exists?(:contractors, :BusinessLicenseNumber)
    add_column :electrics, :Business_License_Class, :string, limit: 16 unless column_exists?(:electrics, :Business_License_Class)
    add_column :electrics, :Business_License_Number, :string, limit: 50 unless column_exists?(:electrics, :Business_License_Number)
  end
end
