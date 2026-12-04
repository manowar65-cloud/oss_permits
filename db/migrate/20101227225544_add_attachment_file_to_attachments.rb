class AddAttachmentFileToAttachments < ActiveRecord::Migration
  def self.up
    add_column :attachments, :data_file_attach_type, :string
    add_column :attachments, :data_file_attach_id, :integer
    add_column :attachments, :data_file_name, :string
    add_column :attachments, :data_file_description, :string
    add_column :attachments, :data_content_type, :string
    add_column :attachments, :data_file_size, :integer
    add_column :attachments, :data_updated_at, :datetime
    add_column :attachments, :data_updated_by, :string
  end

  def self.down
    remove_column :attachments, :data_file_attach_type
    remove_column :attachments, :data_file_attach_id
    remove_column :attachments, :data_file_name
    remove_column :attachments, :data_file_description
    remove_column :attachments, :data_content_type
    remove_column :attachments, :data_file_size
    remove_column :attachments, :data_updated_at
    remove_column :attachments, :data_updated_by
  end
end
