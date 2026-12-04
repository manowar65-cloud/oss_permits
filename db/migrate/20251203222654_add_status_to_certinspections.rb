class AddStatusToCertinspections < ActiveRecord::Migration[8.0]
  def change
    add_column :certinspections, :status, :integer
  end
end
