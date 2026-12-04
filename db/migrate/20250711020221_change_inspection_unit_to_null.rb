class ChangeInspectionUnitToNull < ActiveRecord::Migration[8.0]
  def change
    change_column :inspections, :Unit, :integer, null: true
  end
end
