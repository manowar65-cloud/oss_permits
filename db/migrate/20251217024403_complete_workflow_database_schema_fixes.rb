class CompleteWorkflowDatabaseSchemaFixes < ActiveRecord::Migration[8.0]
  def change
    # Comprehensive migration to fix all workflow database schema issues
    # This replaces the previous failed migrations with a single, careful approach

    # Step 1: Handle total_cost columns for permit models
    # Buildings table - Cost column exists, rename to total_cost
    if column_exists?(:buildings, :Cost) && !column_exists?(:buildings, :total_cost)
      rename_column :buildings, :Cost, :total_cost
      change_column :buildings, :total_cost, :decimal, precision: 10, scale: 2, default: 0.0, null: false
    elsif !column_exists?(:buildings, :total_cost)
      add_column :buildings, :total_cost, :decimal, precision: 10, scale: 2, default: 0.0
    end

    # Electric table - add total_cost if it doesn't exist
    unless column_exists?(:electrics, :total_cost)
      add_column :electrics, :total_cost, :decimal, precision: 10, scale: 2, default: 0.0
    end

    # Plumbing table - job_cost exists, rename to total_cost
    if column_exists?(:plumbings, :job_cost) && !column_exists?(:plumbings, :total_cost)
      rename_column :plumbings, :job_cost, :total_cost
      change_column :plumbings, :total_cost, :decimal, precision: 10, scale: 2
    elsif !column_exists?(:plumbings, :total_cost)
      add_column :plumbings, :total_cost, :decimal, precision: 10, scale: 2, default: 0.0
    end

    # Step 2: Ensure workflow indexes are in place
    unless index_exists?(:workflow_steps, [:workflow_id, :permit_status_id])
      add_index :workflow_steps, [:workflow_id, :permit_status_id], unique: true
    end

    # Step 3: Ensure foreign keys are properly set up (only if they don't exist)
    if table_exists?(:workflow_steps) && table_exists?(:workflows) && column_exists?(:workflow_steps, :workflow_id)
      add_foreign_key :workflow_steps, :workflows, column: :workflow_id unless foreign_key_exists?(:workflow_steps, :workflows)
    end

    if table_exists?(:workflow_steps) && table_exists?(:permit_statuses) && column_exists?(:workflow_steps, :permit_status_id)
      add_foreign_key :workflow_steps, :permit_statuses, column: :permit_status_id unless foreign_key_exists?(:workflow_steps, :permit_statuses)
    end

    # Step 4: Add foreign keys for current_workflow_id on permit tables (only if missing)
    permit_tables = [:buildings, :electrics, :plumbings, :permits, :cofos, :certinspections, :documents, :tickets, :inspections]

    permit_tables.each do |table|
      if table_exists?(table) && table_exists?(:workflows) && column_exists?(table, :current_workflow_id)
        add_foreign_key table, :workflows, column: :current_workflow_id unless foreign_key_exists?(table, :workflows, column: :current_workflow_id)
      end
    end

    # Step 5: Seed default data if tables exist and are empty
    reversible do |dir|
      dir.up do
        # Create default permit statuses if they don't exist
        if table_exists?(:permit_statuses) && PermitStatus.count == 0
          statuses = [
            { name: 'draft', sort_order: 0 },
            { name: 'submitted', sort_order: 1 },
            { name: 'under_review', sort_order: 2 },
            { name: 'request_info', sort_order: 3 },
            { name: 'approved', sort_order: 4 },
            { name: 'pending_inspection', sort_order: 5 },
            { name: 'inspection_scheduled', sort_order: 6 },
            { name: 'inspection_completed', sort_order: 7 },
            { name: 'payment_required', sort_order: 8 },
            { name: 'paid', sort_order: 9 },
            { name: 'issued', sort_order: 10 },
            { name: 'closed', sort_order: 11 },
            { name: 'rejected', sort_order: 12 },
            { name: 'expired', sort_order: 13 }
          ]

          statuses.each do |status|
            PermitStatus.create!(status)
          end
        end

        # Create default workflows if they don't exist
        if table_exists?(:workflows) && Workflow.count == 0
          workflow_types = ['Building', 'Electric', 'Plumbing']

          workflow_types.each do |type|
            Workflow.create!(
              name: "#{type} Permit Workflow",
              permit_type: type,
              is_active: true,
              configuration: {
                auto_approval_threshold: case type
                when 'Building' then 5000
                when 'Electric' then 2000
                when 'Plumbing' then 1500
                else 0
                end,
                inspection_required: true,
                review_deadline_days: 7,
                inspection_deadline_days: 14
              }
            )
          end
        end
      end

      dir.down do
        # Clean up seeded data on rollback
        if table_exists?(:permit_statuses)
          PermitStatus.where(name: ['draft', 'submitted', 'under_review', 'request_info', 'approved', 'pending_inspection', 'inspection_scheduled', 'inspection_completed', 'payment_required', 'paid', 'issued', 'closed', 'rejected', 'expired']).destroy_all
        end

        if table_exists?(:workflows)
          Workflow.where(permit_type: ['Building', 'Electric', 'Plumbing']).destroy_all
        end
      end
    end
  end
end
