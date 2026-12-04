class AddPullerSnapshotToPermits < ActiveRecord::Migration[8.1]
  def change
    add_column :electrics, :puller_snapshot, :text unless column_exists?(:electrics, :puller_snapshot)
    add_column :plumbings, :puller_snapshot, :text unless column_exists?(:plumbings, :puller_snapshot)
    add_column :buildings, :puller_snapshot, :text unless column_exists?(:buildings, :puller_snapshot)
  end
end
