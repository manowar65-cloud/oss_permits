class CreateWorkflowSystem < ActiveRecord::Migration[8.0]
  def change
    # Create permit statuses table
    unless table_exists?(:permit_statuses)
      create_table :permit_statuses do |t|
        t.string :name, null: false
        t.string :description
        t.integer :sort_order, default: 0
        t.boolean :is_active, default: true
        t.timestamps
      end
      add_index :permit_statuses, :name, unique: true unless index_exists?(:permit_statuses, :name)
      add_index :permit_statuses, :is_active unless index_exists?(:permit_statuses, :is_active)
    end

    # Create workflows table
    unless table_exists?(:workflows)
      create_table :workflows do |t|
        t.string :name, null: false
        t.string :permit_type, null: false
        t.boolean :is_active, default: true
        t.json :configuration, default: {}
        t.timestamps
      end
      add_index :workflows, [:permit_type, :is_active] unless index_exists?(:workflows, [:permit_type, :is_active])
      add_index :workflows, :name, unique: true unless index_exists?(:workflows, :name)
    end

    # Create workflow steps table
    unless table_exists?(:workflow_steps)
      create_table :workflow_steps do |t|
        t.references :workflow, null: false, foreign_key: true
        t.references :permit_status, null: false, foreign_key: true
        t.integer :step_order, null: false
        t.boolean :auto_transition, default: false
        t.integer :transition_delay_hours
        t.boolean :notification_required, default: false
        t.json :conditions, default: {}
        t.timestamps
      end
      add_index :workflow_steps, [:workflow_id, :step_order], unique: true unless index_exists?(:workflow_steps, [:workflow_id, :step_order])
      add_index :workflow_steps, [:workflow_id, :permit_status_id], unique: true unless index_exists?(:workflow_steps, [:workflow_id, :permit_status_id])
    end

    # Create status history table
    unless table_exists?(:status_histories)
      create_table :status_histories do |t|
        t.references :trackable, polymorphic: true, null: false
        t.string :old_status
        t.string :new_status, null: false
        t.integer :changed_by_id, limit: 4  # Match users.id type
        t.text :change_reason
        t.json :metadata, default: {}
        t.timestamps
      end
      add_index :status_histories, [:trackable_type, :trackable_id] unless index_exists?(:status_histories, [:trackable_type, :trackable_id])
      add_index :status_histories, :changed_by_id unless index_exists?(:status_histories, :changed_by_id)
      add_index :status_histories, :created_at unless index_exists?(:status_histories, :created_at)
      # Skip foreign key for now to avoid type issues
    end

    # Create workflow audits table
    unless table_exists?(:workflow_audits)
      create_table :workflow_audits do |t|
        t.references :record, polymorphic: true, null: false
        t.string :from_status
        t.string :to_status, null: false
        t.integer :user_id, limit: 4  # Match users.id type
        t.text :reason
        t.integer :workflow_id, limit: 4  # Match workflows.id type
        t.integer :workflow_step_id, limit: 4  # Match workflow_steps.id type
        t.timestamps
      end
      add_index :workflow_audits, [:record_type, :record_id] unless index_exists?(:workflow_audits, [:record_type, :record_id])
      add_index :workflow_audits, :user_id unless index_exists?(:workflow_audits, :user_id)
      add_index :workflow_audits, :workflow_id unless index_exists?(:workflow_audits, :workflow_id)
      add_index :workflow_audits, :created_at unless index_exists?(:workflow_audits, :created_at)
      # Skip foreign keys for now to avoid type issues
    end

    # Create deadlines table
    unless table_exists?(:deadlines)
      create_table :deadlines do |t|
        t.references :trackable, polymorphic: true, null: false
        t.string :deadline_type, null: false
        t.datetime :due_at, null: false
        t.integer :created_by_id, limit: 4  # Match users.id type
        t.boolean :completed, default: false
        t.datetime :completed_at
        t.text :notes
        t.timestamps
      end
      add_index :deadlines, [:trackable_type, :trackable_id] unless index_exists?(:deadlines, [:trackable_type, :trackable_id])
      add_index :deadlines, :due_at unless index_exists?(:deadlines, :due_at)
      add_index :deadlines, :completed unless index_exists?(:deadlines, :completed)
      # Skip foreign key for now to avoid type issues
    end

    # Create in-app notifications table
    unless table_exists?(:in_app_notifications)
      create_table :in_app_notifications do |t|
        t.integer :user_id, limit: 4, null: false  # Match users.id type
        t.json :data, null: false
        t.boolean :read, default: false
        t.datetime :read_at
        t.timestamps
      end
      add_index :in_app_notifications, :user_id unless index_exists?(:in_app_notifications, :user_id)
      add_index :in_app_notifications, :read unless index_exists?(:in_app_notifications, :read)
      add_index :in_app_notifications, :created_at unless index_exists?(:in_app_notifications, :created_at)
      # Skip foreign key for now to avoid type issues
    end

    # Create notification logs table
    unless table_exists?(:workflow_notification_logs)
      create_table :workflow_notification_logs do |t|
        t.string :notification_type, null: false
        t.string :record_type, null: false
        t.integer :record_id, null: false
        t.integer :recipients_count, default: 0
        t.datetime :sent_at, null: false
        t.json :metadata, default: {}
        t.timestamps
      end
      add_index :workflow_notification_logs, [:record_type, :record_id] unless index_exists?(:workflow_notification_logs, [:record_type, :record_id])
      add_index :workflow_notification_logs, :notification_type unless index_exists?(:workflow_notification_logs, :notification_type)
      add_index :workflow_notification_logs, :sent_at unless index_exists?(:workflow_notification_logs, :sent_at)
    end

    # Add workflow columns to existing permit tables
    # Note: Using rescue to handle any duplicate column errors gracefully
    begin
      add_column :permits, :status, :integer, default: 0 unless column_exists?(:permits, :status)
    rescue ActiveRecord::StatementInvalid
      # Column might already exist, skip
    end

    # Handle current_workflow_id column - ensure it's bigint to match workflows.id
    if column_exists?(:permits, :current_workflow_id)
      # If column exists but is wrong type, change it
      current_type = Permit.columns.find { |c| c.name == 'current_workflow_id' }&.sql_type
      if current_type == 'int(11)'
        change_column :permits, :current_workflow_id, :bigint
      end
    else
      add_column :permits, :current_workflow_id, :bigint
    end

    begin
      add_column :permits, :submitted_at, :datetime unless column_exists?(:permits, :submitted_at)
    rescue ActiveRecord::StatementInvalid
      # Column might already exist, skip
    end

    begin
      add_column :permits, :approved_at, :datetime unless column_exists?(:permits, :approved_at)
    rescue ActiveRecord::StatementInvalid
      # Column might already exist, skip
    end

    begin
      add_column :permits, :issued_at, :datetime unless column_exists?(:permits, :issued_at)
    rescue ActiveRecord::StatementInvalid
      # Column might already exist, skip
    end

    begin
      add_column :permits, :expires_at, :datetime unless column_exists?(:permits, :expires_at)
    rescue ActiveRecord::StatementInvalid
      # Column might already exist, skip
    end

    begin
      add_column :permits, :due_date, :datetime unless column_exists?(:permits, :due_date)
    rescue ActiveRecord::StatementInvalid
      # Column might already exist, skip
    end

    # Handle assigned_to column - ensure it's bigint to match users.id
    if column_exists?(:permits, :assigned_to)
      # If column exists but is wrong type, change it
      current_type = Permit.columns.find { |c| c.name == 'assigned_to' }&.sql_type
      if current_type == 'int(11)'
        change_column :permits, :assigned_to, :bigint
      end
    else
      add_column :permits, :assigned_to, :bigint
    end

    begin
      add_column :permits, :priority, :string, default: 'normal' unless column_exists?(:permits, :priority)
    rescue ActiveRecord::StatementInvalid
      # Column might already exist, skip
    end

    # Add foreign key constraints (only if columns exist)
    add_foreign_key :permits, :workflows, column: :current_workflow_id if column_exists?(:permits, :current_workflow_id)
    add_foreign_key :buildings, :workflows, column: :current_workflow_id if column_exists?(:buildings, :current_workflow_id)
    add_foreign_key :electrics, :workflows, column: :current_workflow_id if column_exists?(:electrics, :current_workflow_id)
    add_foreign_key :plumbings, :workflows, column: :current_workflow_id if column_exists?(:plumbings, :current_workflow_id)
    add_foreign_key :cofos, :workflows, column: :current_workflow_id if column_exists?(:cofos, :current_workflow_id)
    add_foreign_key :certinspections, :workflows, column: :current_workflow_id if column_exists?(:certinspections, :current_workflow_id)
    add_foreign_key :documents, :workflows, column: :current_workflow_id if column_exists?(:documents, :current_workflow_id)
    add_foreign_key :tickets, :workflows, column: :current_workflow_id if column_exists?(:tickets, :current_workflow_id)
    add_foreign_key :inspections, :workflows, column: :current_workflow_id if column_exists?(:inspections, :current_workflow_id)
  end
end