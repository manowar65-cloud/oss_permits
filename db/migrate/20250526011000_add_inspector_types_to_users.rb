class AddInspectorTypesToUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :inspector_types, :text
  end
end