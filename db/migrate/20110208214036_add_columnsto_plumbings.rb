class AddColumnstoPlumbings < ActiveRecord::Migration
   def self.up



    add_column :plumbings, :Plans_Submitted, :boolean
    add_column :plumbings, :Liability_Yes,:boolean
    add_column :plumbings, :Liability_No, :boolean
    add_column :plumbings, :Insurance_Type, :string
    add_column :plumbings, :Specify_Insurance, :string
    add_column :plumbings, :Owner_Agent_Signature, :string
    add_column :plumbings, :Owner_Agent, :string
    add_column :plumbings, :updated_at, :datetime
    add_column :plumbings, :updated_by, :string
  end

  def self.down
  
    remove_column :plumbings, :Plans_Submitted
    remove_column :plumbings, :Liability_Yes
    remove_column :plumbings, :Liability_No
    remove_column :plumbings, :Insurance_Type
    remove_column :plumbings, :Specify_Insurance
    remove_column :plumbings, :Owner_Agent_Signature
    remove_column :plumbings, :Owner_Agent
    remove_column :plumbings, :updated_at
    remove_column :plumbings, :updated_by
  end
end
