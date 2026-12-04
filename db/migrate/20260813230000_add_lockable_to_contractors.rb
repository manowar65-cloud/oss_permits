class AddLockableToContractors < ActiveRecord::Migration[8.0]
  def change
    add_column :contractors, :failed_attempts, :integer, default: 0, null: false unless column_exists?(:contractors, :failed_attempts)
    add_column :contractors, :unlock_token, :string unless column_exists?(:contractors, :unlock_token)
    add_column :contractors, :locked_at, :datetime unless column_exists?(:contractors, :locked_at)
    add_index :contractors, :unlock_token, unique: true unless index_exists?(:contractors, :unlock_token)
  end
end
