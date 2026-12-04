class CreateBuildinggroups < ActiveRecord::Migration
  def self.up
    create_table :buildinggroups do |t|
      t.integer :building_id
      t.integer :usegroup_id
      t.string :location
      t.integer :load

      t.timestamps
    end
  end

  def self.down
    drop_table :buildinggroups
  end
end
