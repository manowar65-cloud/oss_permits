require "rails_helper"

RSpec.describe "Rack::Attack", type: :request do
  around do |example|
    previous_enabled = Rack::Attack.enabled
    previous_store = Rack::Attack.cache.store
    Rack::Attack.enabled = true
    Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new
    example.run
  ensure
    Rack::Attack.enabled = previous_enabled
    Rack::Attack.cache.store = previous_store
    Rack::Attack.reset! if Rack::Attack.respond_to?(:reset!)
  end

  it "throttles repeated sign-in posts from one IP" do
    user = create(:user)
    statuses = []
    11.times do
      post user_session_path, params: { user: { email: user.email, password: "wrong-password" } }
      statuses << response.status
    end

    expect(statuses).to include(429)
  end

  it "does not throttle the health check" do
    get "/up"
    expect(response).to have_http_status(:ok)
  end
end
