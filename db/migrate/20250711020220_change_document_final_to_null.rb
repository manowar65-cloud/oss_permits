class ChangeDocumentFinalToNull < ActiveRecord::Migration[8.0]
  def change
    change_column :documents, :Final, :tinyint, null: true
  end
end
