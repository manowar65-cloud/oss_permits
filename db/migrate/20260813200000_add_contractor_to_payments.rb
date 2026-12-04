class AddContractorToPayments < ActiveRecord::Migration[8.0]
  def change
    add_column :payments, :contractor_id, :bigint
    add_index :payments, :contractor_id
    change_column_null :payments, :user_id, true
  end
end
