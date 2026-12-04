class AddJobCostToPlumbings < ActiveRecord::Migration[8.0]
  def change
    add_column :plumbings, :job_cost, :decimal
  end
end
