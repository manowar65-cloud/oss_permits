class RenamePermitStreetAndSlimAssessor < ActiveRecord::Migration[8.1]
  SITE_TABLES = %w[buildings electrics plumbings certinspections documents tickets miscreceipts].freeze

  KEEPER = %w[
    ACCOUNT_NO CITY CLASS CONDO_UNIT LIVING_UNITS
    MAILING_ADDRESS_1 MAILING_ADDRESS_2 MAILING_STREET_NAME MAILING_STREET_NUMBER
    NOTE_1 NOTE_2 NOTE_3 NOTE_4
    OWNER_NAME_1 OWNER_NAME_2 OWNER_NAME_3
    STATE_CLASS STATE_OR_COUNTRY STREET_NAME STREET_NUMBER ZIP_CODE ZONING
  ].freeze

  def up
    SITE_TABLES.each do |table|
      next unless table_exists?(table)
      if column_exists?(table, :Street) && !column_exists?(table, :Street_Name)
        rename_column table, :Street, :Street_Name
      end
    end

    return unless table_exists?(:BASE)

    connection.columns(:BASE).map(&:name).each do |name|
      remove_column :BASE, name unless KEEPER.include?(name)
    end
  end

  def down
    SITE_TABLES.each do |table|
      next unless table_exists?(table)
      if column_exists?(table, :Street_Name) && !column_exists?(table, :Street)
        rename_column table, :Street_Name, :Street
      end
    end
  end
end
