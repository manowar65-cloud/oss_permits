class CreateUsegroups < ActiveRecord::Migration
 def self.up
    create_table "usegroups", :force => true do |t|

      t.column :usegroup,                      :string, :limit =>30

  end
  end
  def self.down
  drop_table "usegroups"
  end
end
