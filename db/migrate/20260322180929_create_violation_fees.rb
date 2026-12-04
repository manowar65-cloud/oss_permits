class CreateViolationFees < ActiveRecord::Migration[8.0]
  def change
    create_table :violation_fees do |t|
      t.string :issue_name, null: false
      t.decimal :first_offense_fee, precision: 10, scale: 2, default: 0
      t.string :recurrence, default: nil  # 'daily' or 'monthly'
      t.decimal :recurrence_fee, precision: 10, scale: 2, default: 0
      t.decimal :max_daily_fee, precision: 10, scale: 2
      t.decimal :max_monthly_fee, precision: 10, scale: 2
      t.boolean :is_active, default: true
      t.date :effective_date
      t.date :expiration_date
      t.timestamps
    end
    add_index :violation_fees, :issue_name
  end
end
