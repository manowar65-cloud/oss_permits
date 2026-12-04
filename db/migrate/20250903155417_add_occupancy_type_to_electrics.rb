class AddOccupancyTypeToElectrics < ActiveRecord::Migration[8.0]
  def change
    add_column :electrics, :occupancy_type, :string
  end
end
