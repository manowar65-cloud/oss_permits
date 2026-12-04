class AddColumnstoContractors < ActiveRecord::Migration
  def self.up
      add_column :contractors, :Type, :string
      add_column :contractors, :Certificate,:string
      add_column :contractors, :Expiration_Date,:date

  end

  def self.down
     remove_column :contractors, :Type
     remove_column :contractors, :Certificate
     remove_column :contractors, :Expiration_Date
  end
end
