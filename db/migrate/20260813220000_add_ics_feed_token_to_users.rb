class AddIcsFeedTokenToUsers < ActiveRecord::Migration[8.0]
  def up
    add_column :users, :ics_feed_token, :string unless column_exists?(:users, :ics_feed_token)
    add_index :users, :ics_feed_token, unique: true unless index_exists?(:users, :ics_feed_token)

    say_with_time "backfill ics_feed_token" do
      ids = connection.select_values("SELECT id FROM users WHERE ics_feed_token IS NULL OR ics_feed_token = ''")
      ids.each do |id|
        token = SecureRandom.urlsafe_base64(32)
        connection.execute(
          ActiveRecord::Base.sanitize_sql_array(
            ["UPDATE users SET ics_feed_token = ? WHERE id = ?", token, id]
          )
        )
      end
    end
  end

  def down
    remove_index :users, :ics_feed_token if index_exists?(:users, :ics_feed_token)
    remove_column :users, :ics_feed_token if column_exists?(:users, :ics_feed_token)
  end
end
