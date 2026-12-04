# Be sure to restart your server when you modify this file.

# Your secret key for verifying the integrity of signed cookies.
# If you change this key, all old signed cookies will become invalid!
# Make sure the secret is at least 30 characters and all random,
# no regular words or you'll be exposed to dictionary attacks.i

Permits::Application.config.secret_key_base =
  if Rails.env.production?
    ENV.fetch("SECRET_KEY_BASE")
  else
    ENV["SECRET_KEY_BASE"].presence || Rails.application.credentials.secret_key_base
  end
