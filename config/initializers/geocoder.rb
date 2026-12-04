# config/initializers/geocoder.rb

# Redis is optional. The previous `cache: Redis.new` made every lookup try
# localhost:6379; when Redis is down, geocoding failed and inspection maps
# had no coordinates.
def geocoder_cache_store
  url = ENV["REDIS_URL"].presence
  return {} if url.blank?

  redis = Redis.new(url: url, connect_timeout: 0.2, reconnect_attempts: 0)
  redis.ping
  redis
rescue StandardError => e
  Rails.logger.warn("Geocoder Redis cache unavailable (#{e.class}: #{e.message}); using in-process cache")
  {}
end

Geocoder.configure(
  lookup: :nominatim,
  ip_lookup: :freegeoip,
  api_key: nil,
  timeout: 5,
  units: :miles,
  cache: geocoder_cache_store,
  http_headers: { "User-Agent" => ENV.fetch("GEOCODER_USER_AGENT", "permits-oss (set GEOCODER_USER_AGENT)") }
)