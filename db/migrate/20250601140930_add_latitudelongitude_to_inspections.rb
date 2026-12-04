class AddLatitudelongitudeToInspections < ActiveRecord::Migration[8.0]
  def change
    add_column :inspections, :latitude, :float
    add_column :inspections, :longitude, :float
  end
end
