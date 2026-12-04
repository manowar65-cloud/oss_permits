class MakeChangedByPolymorphicInStatusHistories < ActiveRecord::Migration[8.0]
def change
    # Only remove foreign key if it exists
    if foreign_key_exists?(:status_histories, :changed_by)
      remove_foreign_key :status_histories, :changed_by
    end

    # Remove the old column(s) if they exist
    remove_column :status_histories, :changed_by_id, if_exists: true
    remove_column :status_histories, :changed_by_type, if_exists: true

    # Add polymorphic reference (no foreign key needed for polymorphic)
    add_reference :status_histories, :changed_by, polymorphic: true, null: false
  end
end
