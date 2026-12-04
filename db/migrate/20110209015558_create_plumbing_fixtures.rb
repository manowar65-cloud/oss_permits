class CreatePlumbingFixtures < ActiveRecord::Migration
  def self.up
    create_table :plumbing_fixtures do |t|
        t.string :Name

      t.timestamps
    end
  end

  def self.down
    drop_table :plumbing_fixtures
  end
end
