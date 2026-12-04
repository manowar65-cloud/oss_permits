class AddFeeFieldsToInspectionsTicketsAppsettings < ActiveRecord::Migration[8.0]
  def change
    # Inspections table
    add_column :inspections, :Reinspection_Fee, :decimal, precision: 10, scale: 2, default: 0
    add_column :inspections, :Reinspection_Paid, :boolean, default: false
    add_column :inspections, :Reinspection_Count, :integer, default: 0
    add_column :inspections, :Reinspection_Required, :boolean, default: false

    # Tickets table
    add_column :tickets, :Fee, :decimal, precision: 10, scale: 2, default: 0
    add_column :tickets, :Payment_Date, :date
    add_column :tickets, :Check_Number, :string
    add_column :tickets, :Paid, :boolean, default: false

    # Appsettings table
    add_column :appsettings, :CofoFee, :decimal, precision: 10, scale: 2, default: 0
    add_column :appsettings, :CertinspectionFee, :decimal, precision: 10, scale: 2, default: 0
    add_column :appsettings, :ReinspectionFee, :decimal, precision: 10, scale: 2, default: 50
  end
end
