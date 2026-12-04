class ChangeLicenseNumberToStringInContractors < ActiveRecord::Migration[8.0]
  def up
    # Change LicenseNumber from INT to VARCHAR to support alphanumeric license numbers
    change_column :contractors, :LicenseNumber, :string, limit: 50
  end

  def down
    # Revert back to INT (this will truncate any alphanumeric values)
    change_column :contractors, :LicenseNumber, :integer
  end
end
