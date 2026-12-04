class AddAttachmentMetadata < ActiveRecord::Migration[8.0]
  def change
    add_column :attachments, :name, :string
    add_column :attachments, :content_type, :string
    add_column :attachments, :description, :string
    add_column :attachments, :updated_by, :string
  end
end