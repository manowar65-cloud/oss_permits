# Point the Stripe Ruby client at stripe-mock only when there is no official
# Stripe secret. Official sk_test_ / sk_live_ keys must use api.stripe.com.
official = ENV["STRIPE_SECRET_KEY"].to_s.start_with?("sk_test_", "sk_live_")
if !official && (base = ENV["STRIPE_MOCK_URL"].presence)
  Stripe.api_base = base
end
