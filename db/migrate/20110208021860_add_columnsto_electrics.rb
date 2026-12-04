class AddColumnstoElectrics < ActiveRecord::Migration
   def self.up
    add_column :electrics, :Feeder_Ampacity, :string
    add_column :electrics, :Recessed_Luminaires, :integer
    add_column :electrics, :Luminaire_Outlet,:integer
    add_column :electrics, :Luminaires, :integer
    add_column :electrics, :Receptacles,:integer
    add_column :electrics, :Switches, :integer
    add_column :electrics, :Ranges, :integer
    add_column :electrics, :Disposals, :integer
    add_column :electrics, :Dishwashers, :integer
    add_column :electrics, :Dryers, :integer
    add_column :electrics, :Water_Heaters, :integer
    add_column :electrics, :Water_Heaters_KW, :integer
    add_column :electrics, :Hydromassage_Bathtubs, :integer
    add_column :electrics, :Paddle_Fans, :integer
    add_column :electrics, :Hot_Tubs,:integer
    add_column :electrics, :Swimming_Pool, :string
    add_column :electrics, :Oil_Burners,:integer
    add_column :electrics, :Gas_Burners, :integer
    add_column :electrics, :AC, :integer
    add_column :electrics, :AC_Tons, :integer
    add_column :electrics, :Heat_Pump, :integer
    add_column :electrics, :Heat_Pump_Tons, :integer
    add_column :electrics, :Heat_Pump_KW, :integer
    add_column :electrics, :Space_Heating_KW, :integer
    add_column :electrics, :Heating_Appliances, :integer
    add_column :electrics, :Heating_Appliances_KW, :integer
    add_column :electrics, :Signs, :integer
    add_column :electrics, :Ballasts, :integer
    add_column :electrics, :Motors, :integer
    add_column :electrics, :Motors_HP, :integer
    add_column :electrics, :Transformers, :integer
    add_column :electrics, :Transformers_KVA, :integer
    add_column :electrics, :Generators, :integer
    add_column :electrics, :Generators_KVA, :integer
    add_column :electrics, :EBUs, :integer
    add_column :electrics, :Fire_Alarm_Zones, :integer
    add_column :electrics, :Fire_Alarm_Initiating_Devices, :integer
    add_column :electrics, :Fire_Alarm_Alerting_Devices, :integer
    add_column :electrics, :Fire_Alarm_Self_Contained_Devices, :integer
    add_column :electrics, :Fire_Alarm_Connection, :string
    add_column :electrics, :Security_System_Devices, :integer
    add_column :electrics, :Data_Wiring_Devices, :integer
    add_column :electrics, :Telecomm_Devices, :integer
    add_column :electrics, :Estimated_Value, :integer
    add_column :electrics, :Work_to_Start, :datetime
    add_column :electrics, :Insurance_Type, :string
    add_column :electrics, :Specify_Insurance, :string
    add_column :electrics, :Owner_Agent_Signature, :string
    add_column :electrics, :Owner_Agent_Phone, :integer
    add_column :electrics, :updated_at, :datetime
    add_column :electrics, :updated_by, :string
  end

  def self.down
    remove_column :electrics, :Feeder_Ampacity
    remove_column  :electrics, :Recessed_Luminaires
    remove_column :electrics, :Luminaire_Outlet
    remove_column :electrics, :Luminaires
    remove_column :electrics, :Receptacles
    remove_column :electrics, :Switches
    remove_column :electrics, :Ranges
    remove_column :electrics, :Disposals
    remove_column :electrics, :Dishwashers
    remove_column :electrics, :Dryers
    remove_column :electrics, :Water_Heaters
    remove_column :electrics, :Water_Heaters_KW
    remove_column :electrics, :Hydromassage_Bathtubs
    remove_column :electrics, :Paddle_Fans
    remove_column :electrics, :Hot_Tubs
    remove_column :electrics, :Swimming_Pool
    remove_column :electrics, :Oil_Burners
    remove_column :electrics, :Gas_Burners
    remove_column :electrics, :AC
    remove_column :electrics, :AC_Tons
    remove_column :electrics, :Heat_Pump
    remove_column :electrics, :Heat_Pump_Tons
    remove_column :electrics, :Heat_Pump_KW
    remove_column :electrics, :Space_Heating_KW
    remove_column :electrics, :Heating_Appliances
    remove_column :electrics, :Heating_Appliances_KW
    remove_column :electrics, :Signs
    remove_column :electrics, :Ballasts
    remove_column :electrics, :Motors
    remove_column :electrics, :Motors_HP
    remove_column :electrics, :Transformers
    remove_column :electrics, :Transformers_KVA
    remove_column :electrics, :Generators
    remove_column :electrics, :Generators_KVA
    remove_column :electrics, :EBUs
    remove_column :electrics, :Fire_Alarm_Zones
    remove_column :electrics, :Fire_Alarm_Initiating_Devices
    remove_column :electrics, :Fire_Alarm_Alerting_Devices
    remove_column :electrics, :Fire_Alarm_Self_Contained_Devices
    remove_column :electrics, :Fire_Alarm_Connection
    remove_column :electrics, :Security_System_Devices
    remove_column :electrics, :Data_Wiring_Devices
    remove_column :electrics, :Telecomm_Devices
    remove_column :electrics, :Estimated_Value
    remove_column :electrics, :Work_to_Start
    remove_column :electrics, :Insurance_Type
    remove_column :electrics, :Specify_Insurance
    remove_column :electrics, :Owner_Agent_Signature
    remove_column :electrics, :Owner_Agent_Phone
    remove_column :electrics, :updated_at
    remove_column :electrics, :updated_by
  end
end
