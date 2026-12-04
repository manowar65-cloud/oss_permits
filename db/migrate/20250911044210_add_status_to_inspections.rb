class AddStatusToInspections < ActiveRecord::Migration[8.0]
  def change
    add_column :inspections, :status, :integer, default: 0 unless column_exists?(:inspections, :status)

    # Set default status based on Pass/Fail fields
    reversible do |dir|
      dir.up do
        # Set status to 5 (issued/closed) if Pass is true
        execute "UPDATE inspections SET status = 5 WHERE Pass = 1 AND status = 0"
        # Set status to 7 (rejected) if Fail is true
        execute "UPDATE inspections SET status = 7 WHERE Fail = 1 AND status = 0"
        # Set status to 2 (under_review) for inspections that haven't been marked Pass or Fail
        execute "UPDATE inspections SET status = 2 WHERE Pass IS NULL AND Fail IS NULL AND status = 0"
      end
    end
  end
end
