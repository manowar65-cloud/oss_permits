class CreatePermitfixture < ActiveRecord::Migration
  def self.up
      create_table :permitfixtures do |t|
      t.integer :plumbing_id
      t.integer :plumbing_fixture_id
      t.string  :location
      t.integer :quantity

      t.timestamps
    end
  end

  def self.down
    drop_table :permitfixtures
  end
end
