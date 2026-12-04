class SeparateMailingStreetAndDropAccessCopies < ActiveRecord::Migration[8.1]
  def up
    if table_exists?(:BASE)
      unless column_exists?(:BASE, :MAILING_STREET_NUMBER)
        add_column :BASE, :MAILING_STREET_NUMBER, :string, limit: 10
      end
      unless column_exists?(:BASE, :MAILING_STREET_NAME)
        add_column :BASE, :MAILING_STREET_NAME, :string, limit: 40
      end
    end

    if table_exists?(:tickets)
      change_column_null :tickets, :Issue, true
      change_column_null :tickets, :Notes, true
      change_column_null :tickets, :docs_content_type, true
      change_column_null :tickets, :docs_file_name, true
      change_column_null :tickets, :docs_file_siza, true
      change_column_null :tickets, :docs_updated_at, true
      change_column_null :tickets, :taken_by, true
      change_column_null :tickets, :updated_by, true
    end

    drop_table :buildings_copy, if_exists: true
    drop_table :violations_query, if_exists: true
  end

  def down
    if table_exists?(:BASE)
      remove_column :BASE, :MAILING_STREET_NUMBER if column_exists?(:BASE, :MAILING_STREET_NUMBER)
      remove_column :BASE, :MAILING_STREET_NAME if column_exists?(:BASE, :MAILING_STREET_NAME)
    end
  end
end
