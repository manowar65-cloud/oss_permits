class RemovePaperclipColumns2 < ActiveRecord::Migration[8.0]
  def change
    
    
   
   
    remove_column :attachments, :data_file_attach_type, :string
    remove_column :attachments, :data_file_attach_id, :integer
  end
end