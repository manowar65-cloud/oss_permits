require "rails_helper"

RSpec.describe "Password resets", type: :request do
  let(:user) { create(:user, password: "password123", password_confirmation: "password123") }

  around do |example|
    previous = ActionMailer::Base.perform_deliveries
    ActionMailer::Base.perform_deliveries = true
    ActionMailer::Base.deliveries.clear
    example.run
  ensure
    ActionMailer::Base.perform_deliveries = previous
    ActionMailer::Base.deliveries.clear
  end

  it "sends a reset email and changes the password with the raw token" do
    post user_password_path, params: { user: { email: user.email } }
    expect(response).to redirect_to(new_user_session_path)
    expect(ActionMailer::Base.deliveries.size).to eq(1)

    raw_token, hashed_token = Devise.token_generator.generate(User, :reset_password_token)
    user.update!(reset_password_token: hashed_token, reset_password_sent_at: Time.current)

    get edit_user_password_path, params: { reset_password_token: raw_token }
    expect(response).to have_http_status(:ok)

    put user_password_path, params: {
      user: {
        reset_password_token: raw_token,
        password: "newpassword123",
        password_confirmation: "newpassword123"
      }
    }
    expect(response).to redirect_to(root_path)
    expect(user.reload.valid_password?("newpassword123")).to be true
    expect(user.valid_password?("password123")).to be false
  end

  it "rejects an expired reset token" do
    raw_token, hashed_token = Devise.token_generator.generate(User, :reset_password_token)
    user.update!(reset_password_token: hashed_token, reset_password_sent_at: 7.hours.ago)

    put user_password_path, params: {
      user: {
        reset_password_token: raw_token,
        password: "newpassword123",
        password_confirmation: "newpassword123"
      }
    }
    expect(user.reload.valid_password?("password123")).to be true
  end
end
