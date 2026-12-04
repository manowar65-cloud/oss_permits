class CreateCertificateFees < ActiveRecord::Migration[8.0]
  def change
    create_table :certificate_fees do |t|
      t.string :certificate_type, null: false  # 'cofo' or 'certinspection'
      t.decimal :fee, precision: 10, scale: 2, default: 0
      t.boolean :is_active, default: true
      t.timestamps
    end
    add_index :certificate_fees, :certificate_type
  end
end
