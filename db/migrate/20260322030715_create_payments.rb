class CreatePayments < ActiveRecord::Migration[8.0]
  def change
    create_table :payments do |t|
      t.string :payment_number, null: false
      t.string :paymentable_type, null: false
      t.bigint :paymentable_id, null: false
      t.bigint :user_id, null: false
      t.bigint :processed_by_id
      t.decimal :amount, precision: 10, scale: 2, null: false
      t.integer :status, default: 0
      t.integer :payment_method
      t.string :stripe_payment_intent_id
      t.string :stripe_charge_id
      t.text :failure_reason
      t.string :receipt_url
      t.string :notes
      t.datetime :processed_at
      t.timestamps
    end

    add_index :payments, :payment_number, unique: true
    add_index :payments, :stripe_payment_intent_id
    add_index :payments, [:paymentable_type, :paymentable_id]
    add_index :payments, :status
    add_index :payments, :created_at
  end
end
