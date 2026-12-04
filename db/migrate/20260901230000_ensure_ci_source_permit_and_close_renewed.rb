class EnsureCiSourcePermitAndCloseRenewed < ActiveRecord::Migration[8.1]
  def up
    unless column_exists?(:certinspections, :Source_Permit)
      add_column :certinspections, :Source_Permit, :string, limit: 50
    end
    unless column_exists?(:certinspections, :inactive)
      add_column :certinspections, :inactive, :boolean, default: false
    end
    Certinspection.reset_column_information
    Certinspection.backfill_cycle_links!
  end

  def down
  end
end
