class ExpandLicenseclasses < ActiveRecord::Migration[8.0]
  NAME_MAP = {
    "Master Electrician" => { code: "A", trade: "Electric", state: "MA", slot: "applicant" },
    "Journeyman Electrician" => { code: "E", trade: "Electric", state: "MA", slot: "licensee" },
    "Master Plumber" => { code: "MP", trade: "Plumbing", state: "MA", slot: "both" },
    "Journeyman Plumber" => { code: "JP", trade: "Plumbing", state: "MA", slot: "both" },
    "Master Gas Fitter" => { code: "MG", trade: "Gas", state: "MA", slot: "both" },
    "Journeyman Gas Fitter" => { code: "JG", trade: "Gas", state: "MA", slot: "both" },
    "Construction Supervisor" => { code: "CS", trade: "Building", state: "MA", slot: "both" },
    "Architect" => { code: "AR", trade: "Building", state: "MA", slot: "both" },
    "Engineer" => { code: "PE", trade: "Building", state: "MA", slot: "both" },
    "HIC" => { code: "HIC", trade: "Building", state: "MA", slot: "both" }
  }.freeze

  CONTRACTOR_CLASS_MAP = {
    "Master Electrician" => "A",
    "Journeyman Electrician" => "E",
    "Master Plumber" => "MP",
    "Journeyman Plumber" => "JP",
    "Master Gas Fitter" => "MG",
    "Master Gasfitter" => "MG",
    "Journeyman Gas Fitter" => "JG",
    "Journeyman Gasfitter" => "JG",
    "Construction Supervisor" => "CS",
    "Architect" => "AR",
    "Engineer" => "PE",
    "Home Improvement Contractor" => "HIC"
  }.freeze

  def up
    add_column :licenseclasses, :code, :string, limit: 16 unless column_exists?(:licenseclasses, :code)
    add_column :licenseclasses, :description, :string unless column_exists?(:licenseclasses, :description)
    add_column :licenseclasses, :trade, :string, limit: 20 unless column_exists?(:licenseclasses, :trade)
    add_column :licenseclasses, :state, :string, limit: 4 unless column_exists?(:licenseclasses, :state)
    add_column :licenseclasses, :slot, :string, limit: 16 unless column_exists?(:licenseclasses, :slot)

    say_with_time "Backfill existing license class names to codes" do
      NAME_MAP.each do |name, attrs|
        execute <<~SQL.squish
          UPDATE licenseclasses
          SET code = #{quote(attrs[:code])},
              trade = #{quote(attrs[:trade])},
              state = #{quote(attrs[:state])},
              slot = #{quote(attrs[:slot])},
              description = #{quote(name)}
          WHERE Name = #{quote(name)} AND (code IS NULL OR code = '')
        SQL
      end
    end

    Licenseclass.reset_column_information
    Licenseclass.seed_catalog!

    say_with_time "Store contractor LicenseClass as the letter/code" do
      CONTRACTOR_CLASS_MAP.each do |name, code|
        execute <<~SQL.squish
          UPDATE contractors
          SET LicenseClass = #{quote(code)}
          WHERE LicenseClass = #{quote(name)}
        SQL
      end
    end

    add_index :licenseclasses, [:state, :code], unique: true, name: "index_licenseclasses_on_state_and_code" unless index_exists?(:licenseclasses, [:state, :code], name: "index_licenseclasses_on_state_and_code")
  end

  def down
    remove_index :licenseclasses, name: "index_licenseclasses_on_state_and_code" if index_exists?(:licenseclasses, name: "index_licenseclasses_on_state_and_code")
    remove_column :licenseclasses, :slot if column_exists?(:licenseclasses, :slot)
    remove_column :licenseclasses, :state if column_exists?(:licenseclasses, :state)
    remove_column :licenseclasses, :trade if column_exists?(:licenseclasses, :trade)
    remove_column :licenseclasses, :description if column_exists?(:licenseclasses, :description)
    remove_column :licenseclasses, :code if column_exists?(:licenseclasses, :code)
  end
end
