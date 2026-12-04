class AddWorkflowColumnsToPermitModels < ActiveRecord::Migration[8.0]
  def change
    # Add workflow columns to Building table
    add_column :buildings, :status, :integer, default: 0 unless column_exists?(:buildings, :status)
    add_column :buildings, :current_workflow_id, :bigint unless column_exists?(:buildings, :current_workflow_id)
    add_column :buildings, :submitted_at, :datetime unless column_exists?(:buildings, :submitted_at)
    add_column :buildings, :approved_at, :datetime unless column_exists?(:buildings, :approved_at)
    add_column :buildings, :issued_at, :datetime unless column_exists?(:buildings, :issued_at)
    add_column :buildings, :expires_at, :datetime unless column_exists?(:buildings, :expires_at)
    add_column :buildings, :due_date, :datetime unless column_exists?(:buildings, :due_date)
    add_column :buildings, :assigned_to, :bigint unless column_exists?(:buildings, :assigned_to)
    add_column :buildings, :priority, :string, default: 'normal' unless column_exists?(:buildings, :priority)

    # Add workflow columns to Electric table
    add_column :electrics, :status, :integer, default: 0 unless column_exists?(:electrics, :status)
    add_column :electrics, :current_workflow_id, :bigint unless column_exists?(:electrics, :current_workflow_id)
    add_column :electrics, :submitted_at, :datetime unless column_exists?(:electrics, :submitted_at)
    add_column :electrics, :approved_at, :datetime unless column_exists?(:electrics, :approved_at)
    add_column :electrics, :issued_at, :datetime unless column_exists?(:electrics, :issued_at)
    add_column :electrics, :expires_at, :datetime unless column_exists?(:electrics, :expires_at)
    add_column :electrics, :due_date, :datetime unless column_exists?(:electrics, :due_date)
    add_column :electrics, :assigned_to, :bigint unless column_exists?(:electrics, :assigned_to)
    add_column :electrics, :priority, :string, default: 'normal' unless column_exists?(:electrics, :priority)

    # Add workflow columns to Plumbing table
    add_column :plumbings, :status, :integer, default: 0 unless column_exists?(:plumbings, :status)
    add_column :plumbings, :current_workflow_id, :bigint unless column_exists?(:plumbings, :current_workflow_id)
    add_column :plumbings, :submitted_at, :datetime unless column_exists?(:plumbings, :submitted_at)
    add_column :plumbings, :approved_at, :datetime unless column_exists?(:plumbings, :approved_at)
    add_column :plumbings, :issued_at, :datetime unless column_exists?(:plumbings, :issued_at)
    add_column :plumbings, :expires_at, :datetime unless column_exists?(:plumbings, :expires_at)
    add_column :plumbings, :due_date, :datetime unless column_exists?(:plumbings, :due_date)
    add_column :plumbings, :assigned_to, :bigint unless column_exists?(:plumbings, :assigned_to)
    add_column :plumbings, :priority, :string, default: 'normal' unless column_exists?(:plumbings, :priority)

    # Add foreign key constraints
    add_foreign_key :buildings, :workflows, column: :current_workflow_id if column_exists?(:buildings, :current_workflow_id)
    add_foreign_key :electrics, :workflows, column: :current_workflow_id if column_exists?(:electrics, :current_workflow_id)
    add_foreign_key :plumbings, :workflows, column: :current_workflow_id if column_exists?(:plumbings, :current_workflow_id)
  end
end
