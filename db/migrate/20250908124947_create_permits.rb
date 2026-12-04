class CreatePermits < ActiveRecord::Migration[8.0]
  def change
    create_table :permits do |t|
      t.string :Permit, null: false
      t.datetime :EntryDate, null: false
      t.string :Address, null: false
      t.string :Owner, null: false
      t.string :ACCOUNT_NO
      t.string :Permit_Type
      t.string :Status
      t.string :Description
      t.string :Unit
      t.decimal :Fee, precision: 10, scale: 2
      t.string :LicenseNumber
      t.timestamps
    end

    add_index :permits, :Permit, unique: true
    add_index :permits, :ACCOUNT_NO
    add_index :permits, :LicenseNumber
  end
end
