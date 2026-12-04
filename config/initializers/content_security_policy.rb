# Be sure to restart your server when you modify this file.

# Content Security Policy configuration for CSP compliance
# See .opencode/plans/security_remediation_plan.md for details

Rails.application.config.content_security_policy do |policy|
  policy.default_src :self

  # Scripts: Self + external resources + nonce for inline scripts
  # Nonce allows specific inline scripts while blocking others
  policy.script_src :self,
    'https://unpkg.com',
    'https://cdnjs.cloudflare.com',
    'https://cdn.jsdelivr.net',
    'https://ajax.googleapis.com',
    'https://fonts.googleapis.com',
    'https://js.stripe.com'

  # Styles: Self + unsafe-inline for dynamic styles from helpers
  # Note: Most static styles have been refactored to utility CSS classes
  # but some dynamic styles (e.g., workflow_status_color) still need inline
  policy.style_src :self,
    'https://unpkg.com',
    'https://cdnjs.cloudflare.com',
    'https://cdn.jsdelivr.net',
    'https://ajax.googleapis.com',
    'https://fonts.googleapis.com',
    "'unsafe-inline'"

  # Images: Self + data URIs + external map tiles
  policy.img_src :self,
    :data,
    'https://*.tile.openstreetmap.org',
    'https://unpkg.com',
    'https://cdnjs.cloudflare.com'

  # Fonts: Self + Google Fonts + data for base64 fonts
  policy.font_src :self,
    'https://fonts.gstatic.com',
    'https://fonts.googleapis.com',
    'https://cdnjs.cloudflare.com',
    'https://unpkg.com',
    :data

  # Connections: Self + external APIs for maps + CDN for devtools
  policy.connect_src :self,
    'https://*.tile.openstreetmap.org',
    'https://nominatim.openstreetmap.org',
    'https://unpkg.com',
    'https://cdn.jsdelivr.net',
    'https://cdnjs.cloudflare.com',
    'https://api.stripe.com',
    'https://*.stripe.com'

  policy.frame_src :self, 'https://js.stripe.com', 'https://hooks.stripe.com', 'https://*.stripe.com'

  # Object media: For PDF viewing
  policy.object_src :self

  # Upgrade insecure requests for production
  if Rails.env.production?
    policy.upgrade_insecure_requests :true
  end
end

# Generate nonce for inline scripts
Rails.application.config.content_security_policy_nonce_generator = ->(request) { SecureRandom.base64(32) }

# Specify which directives get nonces
Rails.application.config.content_security_policy_nonce_directives = %w[script-src]
