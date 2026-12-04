class NormalizePermitLicenseClassCodes < ActiveRecord::Migration[8.1]
  def up
    say_with_time "Map plumbing license titles to codes" do
      execute <<~SQL.squish
        UPDATE plumbings SET Plumber_License_Type = CASE
          WHEN Plumber_License_Type IN ('Master Plumber') THEN 'MP'
          WHEN Plumber_License_Type IN ('Journeyman Plumber') THEN 'JP'
          WHEN Plumber_License_Type IN ('Master Gas Fitter', 'Master Gasfitter', 'Master GasFitter') THEN 'MG'
          WHEN Plumber_License_Type IN ('Journeyman Gas Fitter', 'Journeyman Gasfitter', 'Journeyman GasFitter') THEN 'JG'
          ELSE Plumber_License_Type
        END
        WHERE Plumber_License_Type IN (
          'Master Plumber', 'Journeyman Plumber',
          'Master Gas Fitter', 'Master Gasfitter', 'Master GasFitter',
          'Journeyman Gas Fitter', 'Journeyman Gasfitter', 'Journeyman GasFitter'
        )
      SQL
    end

    say_with_time "Map electric applicant titles to codes" do
      execute <<~SQL.squish
        UPDATE electrics SET License_Class = CASE
          WHEN License_Class IN ('Master Electrician') THEN 'A'
          WHEN License_Class IN ('Journeyman Electrician') THEN 'E'
          WHEN License_Class IN ('Systems Contractor') THEN 'C'
          WHEN License_Class IN ('Systems Technician') THEN 'D'
          ELSE License_Class
        END
        WHERE License_Class IN (
          'Master Electrician', 'Journeyman Electrician',
          'Systems Contractor', 'Systems Technician'
        )
      SQL
    end

    say_with_time "Map electric licensee titles to codes" do
      execute <<~SQL.squish
        UPDATE electrics SET License_Class_Two = CASE
          WHEN License_Class_Two IN ('Journeyman Electrician') THEN 'E'
          WHEN License_Class_Two IN ('Journeyman Electrician (Class B)') THEN 'B'
          WHEN License_Class_Two IN ('Systems Technician') THEN 'D'
          ELSE License_Class_Two
        END
        WHERE License_Class_Two IN (
          'Journeyman Electrician', 'Journeyman Electrician (Class B)', 'Systems Technician'
        )
      SQL
    end
  end

  def down
    # Codes are the stored form. Titles can still be displayed from licenseclasses.
  end
end
