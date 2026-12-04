# Rate limiting. Disabled in test unless ENABLE_RACK_ATTACK=1.
require "rack/attack"

class Rack::Attack
  throttle("req/ip", limit: 300, period: 5.minutes) do |req|
    req.ip unless req.path.start_with?("/assets") || req.path == "/up"
  end

  throttle("logins/ip", limit: 10, period: 1.minute) do |req|
    req.ip if req.post? && (req.path == "/users/sign_in" || req.path == "/contractor/login")
  end

  throttle("logins/email", limit: 8, period: 5.minutes) do |req|
    next unless req.post? && (req.path == "/users/sign_in" || req.path == "/contractor/login")

    email = req.params.dig("user", "email") || req.params.dig("contractor", "email")
    email.to_s.downcase.strip.presence
  end

  self.throttled_responder = lambda do |_request|
    [429, { "Content-Type" => "text/plain" }, ["Too many requests. Try again later.\n"]]
  end
end

Rack::Attack.enabled = !Rails.env.test? || ENV["ENABLE_RACK_ATTACK"] == "1"
