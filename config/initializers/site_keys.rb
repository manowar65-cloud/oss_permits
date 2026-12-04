# Legacy restful-auth pepper. Unused by Devise; kept only so any leftover
# reference does not load a committed secret.
REST_AUTH_SITE_KEY = ENV.fetch("REST_AUTH_SITE_KEY") do
  if Rails.env.production?
    raise "REST_AUTH_SITE_KEY must be set in production if this constant is required"
  end
  "development-only-rest-auth-site-key"
end

REST_AUTH_DIGEST_STRETCHES = 10
