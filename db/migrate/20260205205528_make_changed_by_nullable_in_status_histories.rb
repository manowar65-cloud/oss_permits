class MakeChangedByNullableInStatusHistories < ActiveRecord::Migration[8.0]
  def change
    change_column_null :status_histories, :changed_by_type, true
    change_column_null :status_histories, :changed_by_id,   true
  end
end
