require "rails_helper"

RSpec.describe "Devise lockable", type: :request do
  let(:password) { "password123" }
  let(:user) { create(:user, password: password, password_confirmation: password) }

  it "locks a user after the maximum failed sign-in attempts" do
    Devise.maximum_attempts.times do
      post user_session_path, params: { user: { email: user.email, password: "wrong-password" } }
    end

    expect(user.reload.access_locked?).to be true

    post user_session_path, params: { user: { email: user.email, password: password } }
    expect(response).not_to redirect_to(root_path)
    expect(user.reload.access_locked?).to be true
  end

  it "lets a user sign in after lock_access is cleared" do
    user.lock_access!
    user.unlock_access!

    post user_session_path, params: { user: { email: user.email, password: password } }
    expect(response).to redirect_to(root_path)
  end

  it "locks an online contractor after failed attempts" do
    contractor = create(:contractor, :online_access, password: password, password_confirmation: password)

    Devise.maximum_attempts.times do
      post contractor_session_path, params: { contractor: { email: contractor.Email, password: "wrong-password" } }
    end

    expect(contractor.reload.access_locked?).to be true
  end
end
