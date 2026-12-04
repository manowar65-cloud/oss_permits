class WidenDocumentPermit < ActiveRecord::Migration[8.0]
  def change
    change_column :documents, :Permit, :string, limit: 20
  end
end
