class AddPolymorphicToAttachments < ActiveRecord::Migration[8.0]
  def change
    add_column :attachments, :attachable_type, :string
    add_column :attachments, :attachable_id, :bigint
    add_index :attachments, [:attachable_type, :attachable_id]
  end
end