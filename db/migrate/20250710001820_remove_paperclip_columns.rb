class RemovePaperclipColumns < ActiveRecord::Migration[8.0]
  def change
    # Move data to Active Storage first (see migration script below)
    remove_column :attachments, :data_file_name, :string
    remove_column :attachments, :data_content_type, :string
    remove_column :attachments, :data_updated_by, :string
    remove_column :attachments, :data_updated_at, :datetime
  end
end