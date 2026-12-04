# db/migrate/20250525233000_rehash_passwords.rb
class RehashPasswords < ActiveRecord::Migration[8.0]
  def up
    User.find_each do |user|
      if user.encrypted_password.present? && !user.encrypted_password.start_with?("$2a$")
        # Skip rehashing if password is invalid; require reset
        user.update_columns(encrypted_password: Devise::Encryptor.digest(User, user.encrypted_password))
      end
    end
  end

  def down
    # No-op; cannot revert to SHA-512 without original passwords
  end
end