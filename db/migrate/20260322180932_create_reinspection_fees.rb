class CreateReinspectionFees < ActiveRecord::Migration[8.0]
  def change
    create_table :reinspection_fees do |t|
      t.string :inspection_type, null: false  # Final, Rough, Temp, Service
      t.string :permit_type, default: 'All'   # Building, Electric, Plumbing, All
      t.decimal :base_fee, precision: 10, scale: 2, default: 50
      t.decimal :second_fee, precision: 10, scale: 2, default: 100
      t.decimal :third_fee, precision: 10, scale: 2, default: 200
      t.boolean :is_active, default: true
      t.timestamps
    end
    add_index :reinspection_fees, [:inspection_type, :permit_type]
  end
end
