class AddSourcePermitAndInactiveToCertinspections < ActiveRecord::Migration[8.1]
  def change
    add_column :certinspections, :Source_Permit, :string, limit: 50
    add_column :certinspections, :inactive, :boolean, default: false
  end
end
