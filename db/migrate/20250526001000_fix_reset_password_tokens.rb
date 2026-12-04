# db/migrate/20250526001000_fix_reset_password_tokens.rb
class FixResetPasswordTokens < ActiveRecord::Migration[8.0]
  def up
    User.find_each do |user|
      if user.encrypted_password.present? && !user.encrypted_password.start_with?("$2a$")
        raw_token, hashed_token = Devise.token_generator.generate(User, :reset_password_token)
        user.update_columns(
          encrypted_password: "",
          reset_password_token: hashed_token,
          reset_password_sent_at: Time.now
        )
        # Send reset email (optional, for immediate notification)
        UserMailer.with(user: user, token: raw_token).reset_password_instructions.deliver_later
      end
    end
  end

  def down
    # No-op; cannot revert without original tokens
  end
end