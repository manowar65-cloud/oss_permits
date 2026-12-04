class SeedA1C1LicenseClasses < ActiveRecord::Migration[8.0]
  def up
    Licenseclass.seed_catalog! if defined?(Licenseclass) && Licenseclass.column_names.include?("code")
  end

  def down
    Licenseclass.where(state: "MA", code: %w[A1 C1]).delete_all if defined?(Licenseclass)
  end
end
