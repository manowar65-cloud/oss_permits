class AddExpirationFieldsToPermits < ActiveRecord::Migration[8.0]
  def change
    add_column :electrics, :is_ongoing, :boolean, default: false unless column_exists?(:electrics, :is_ongoing)
    add_column :electrics, :last_activity_at, :datetime unless column_exists?(:electrics, :last_activity_at)

    add_column :buildings, :is_ongoing, :boolean, default: false unless column_exists?(:buildings, :is_ongoing)
    add_column :buildings, :last_activity_at, :datetime unless column_exists?(:buildings, :last_activity_at)

    add_column :plumbings, :is_ongoing, :boolean, default: false unless column_exists?(:plumbings, :is_ongoing)
    add_column :plumbings, :last_activity_at, :datetime unless column_exists?(:plumbings, :last_activity_at)
  end
end
