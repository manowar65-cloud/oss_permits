class RequireContractorLicenseClass < ActiveRecord::Migration[8.0]
  def up
    say_with_time "Backfill blank contractor LicenseClass" do
      execute <<~SQL.squish
        UPDATE contractors
        SET LicenseClass = CASE
          WHEN LicenseType IN ('Electric') THEN 'Master Electrician'
          WHEN LicenseType IN ('Plumbing') THEN 'Master Plumber'
          WHEN LicenseType IN ('Gas') THEN 'Master Gas Fitter'
          WHEN LicenseType IN ('Building') THEN 'Construction Supervisor'
          ELSE 'Unknown'
        END
        WHERE LicenseClass IS NULL OR TRIM(LicenseClass) = ''
      SQL
    end

    change_column :contractors, :LicenseClass, :string, limit: 30, null: false
  end

  def down
    change_column :contractors, :LicenseClass, :string, limit: 30, null: true
  end
end
