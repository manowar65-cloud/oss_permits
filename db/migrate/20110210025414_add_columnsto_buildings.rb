class AddColumnstoBuildings < ActiveRecord::Migration
    def self.up
    add_column :buildings, :Accepted_Street, :boolean
    add_column :buildings,:Lot_Area, :integer
    add_column :buildings,:Frontage, :integer
    add_column :buildings,:Front_Yard_Setback_Required, :integer
    add_column :buildings,:Front_Yard_Setback_Provided, :integer
    add_column :buildings,:Side_Yard_Setback_Required, :integer
    add_column :buildings,:Side_Yard_Setback_Provided, :integer
    add_column :buildings,:Rear_Yard_Setback_Required, :integer
    add_column :buildings,:Rear_Yard_Setback_Provided, :integer
    add_column :buildings,:Water_Supply, :string
    add_column :buildings,:Flood_Zone, :string
    add_column :buildings,:Outside_Flood_Zone, :boolean
    add_column :buildings,:Sewage_Disposal_System, :string
    add_column :buildings,:Owner_Street,:string
    add_column :buildings,:Owner_Street_Number,:string
    add_column :buildings,:Owner_City,:string
    add_column :buildings,:Owner_State,:string
    add_column :buildings,:Owner_Zip,:string
    add_column :buildings,:Agent,:string
    add_column :buildings,:Agent_Street,:string
    add_column :buildings,:Agent_Street_Number,:string
    add_column :buildings,:Agent_City,:string
    add_column :buildings,:Agent_State,:string
    add_column :buildings,:Agent_Zip,:string
    add_column :buildings,:Agent_Phone,:string
    add_column :buildings,:Building_Cost,:string
    add_column :buildings,:Electrical_Cost,:string
    add_column :buildings,:Plumbing_Cost,:string
    add_column :buildings,:Mechanical_Hvac_Cost,:string
    add_column :buildings,:Mechanical_Fire_Cost,:string
    add_column :buildings,:Signed_Workers_Comp,:boolean
    add_column :buildings,:Owner_Authorization,:boolean
    add_column :buildings,:Owner_Authorized_Agent,:string
    add_column :buildings,:Owner_Agent_Declaration,:string
    add_column :buildings,:HIC,:integer
    add_column :buildings,:General_Contractor,:integer
    add_column :buildings,:General_Contractor_Applicable,:boolean
    add_column :buildings,:General_Contractor_Not_Applicable,:boolean
    add_column :buildings,:Architect_Not_Applicable,:boolean
    add_column :buildings,:Engineer_One,:integer
    add_column :buildings,:Engineer_Two,:integer
    add_column :buildings,:Engineer_Three,:integer
    add_column :buildings,:Engineer_Four,:integer
    add_column :buildings,:Engineer_Five,:integer
    add_column :buildings,:Engineer_Six,:integer
    add_column :buildings,:Engineer_One_Resposibility,:string
    add_column :buildings,:Engineer_Two_Resposibility,:string
    add_column :buildings,:Engineer_Three_Resposibility,:string
    add_column :buildings,:Engineer_Four_Resposibility,:string
    add_column :buildings,:Engineer_Five_Resposibility,:string
    add_column :buildings,:Engineer_Six_Resposibility,:string



    add_column :buildings,:Existing_Use_Group,:string
    add_column :buildings,:Existing_Hazard_Index,:integer
    add_column :buildings,:Proposed_Use_Group,:string
    add_column :buildings,:Proposed_Hazard_Index,:integer

    add_column :buildings,:Existing_Stories,:string
    add_column :buildings,:Existing_Floor_Area,:string
    add_column :buildings,:Existing_Total_Area,:string
    add_column :buildings,:Existing_Total_Height,:string

     add_column :buildings,:Structural_Peer_Review,:boolean


    add_column :buildings, :Liability, :boolean
    add_column :buildings, :Insurance_Type, :string
    add_column :buildings, :Specify_Insurance, :string
    add_column :buildings, :Owner_Agent_Signature, :string
    add_column :buildings, :Owner_Agent, :string
    add_column :buildings, :updated_at, :datetime
    add_column :buildings, :updated_by, :string
  end

  def self.down
   remove_column :buildings, :Accepted_Street
    remove_column :buildings,:Lot_Area
    remove_column :buildings,:Frontage
    remove_column :buildings,:Front_Yard_Setback_Required
    remove_column :buildings,:Front_Yard_Setback_Provided
    remove_column :buildings,:Side_Yard_Setback_Required
    remove_column :buildings,:Side_Yard_Setback_Provided
    remove_column :buildings,:Rear_Yard_Setback_Required
    remove_column :buildings,:Rear_Yard_Setback_Provided
    remove_column :buildings,:Water_Supply
    remove_column :buildings,:Flood_Zone
    remove_column :buildings,:Outside_Flood_Zone
    remove_column :buildings,:Sewage_Disposal_System
    remove_column :buildings,:Owner_Street
    remove_column :buildings,:Owner_Street_Number
    remove_column :buildings,:Owner_City
    remove_column :buildings,:Owner_State
    remove_column :buildings,:Owner_Zip
    remove_column :buildings,:Agent
    remove_column :buildings,:Agent_Street
    remove_column :buildings,:Agent_Street_Number
    remove_column :buildings,:Agent_City
    remove_column :buildings,:Agent_State
    remove_column :buildings,:Agent_Zip
    remove_column :buildings,:Agent_Phone
    remove_column :buildings,:Building_Cost
    remove_column :buildings,:Electrical_Cost
    remove_column :buildings,:Plumbing_Cost
    remove_column :buildings,:Mechanical_Hvac_Cost
    remove_column :buildings,:Mechanical_Fire_Cost
    remove_column :buildings,:Signed_Workers_Comp
    remove_column :buildings,:Owner_Authorization
    remove_column :buildings,:Owner_Authorized_Agent
    remove_column :buildings,:Owner_Agent_Declaration
    remove_column :buildings,:HIC
    remove_column :buildings,:General_Contractor
    remove_column :buildings,:General_Contractor_Applicable
    remove_column :buildings,:General_Contractor_Not_Applicable
    remove_column :buildings,:Architect_Not_Applicable
    remove_column :buildings,:Engineer_One 
    remove_column :buildings,:Engineer_Two
    remove_column :buildings,:Engineer_Three
    remove_column :buildings,:Engineer_Four
    remove_column :buildings,:Engineer_Five
    remove_column :buildings,:Engineer_Six
    remove_column :buildings,:Engineer_One_Resposibility
    remove_column :buildings,:Engineer_Two_Resposibility
    remove_column :buildings,:Engineer_Three_Resposibility
    remove_column :buildings,:Engineer_Four_Resposibility
    remove_column :buildings,:Engineer_Five_Resposibility
    remove_column :buildings,:Engineer_Six_Resposibility

    remove_column :buildings,:Existing_Use_Group
    remove_column :buildings,:Existing_Hazard_Index
    remove_column :buildings,:Proposed_Use_Group
    remove_column :buildings,:Proposed_Hazard_Index

    remove_column :buildings,:Existing_Stories
    remove_column :buildings,:Existing_Floor_Area
    remove_column :buildings,:Existing_Total_Area
    remove_column :buildings,:Existing_Total_Height

     remove_column :buildings,:Structural_Peer_Review

    remove_column :buildings, :Liability
    remove_column :buildings, :Insurance_Type
    remove_column :buildings, :Specify_Insurance
    remove_column :buildings, :Owner_Agent_Signature
    remove_column :buildings, :Owner_Agent
    remove_column :buildings, :updated_at
    remove_column :buildings, :updated_by
  end
end
