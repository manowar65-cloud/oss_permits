class ChangeStipulationLengthInCofos < ActiveRecord::Migration[8.0]
  def change
    change_column :cofos, :Stipulations, :string, limit: 255
  end
end
