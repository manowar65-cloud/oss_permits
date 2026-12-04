# config/environments/development.rb
Rails.application.configure do
   
# Propshaft asset pipeline settings
  config.assets.compile = true
  config.assets.precompile = []
  config.assets.digest = true
  # Code reloading for immediate changes (default in development)
  config.enable_reloading = true

  # Disable eager loading (default in development)
  config.eager_load = false

  # Show full error reports (default in development)
  config.consider_all_requests_local = true

  # Enable server timing for performance insights
  config.server_timing = true

  # Action Controller caching (toggle with `rails dev:cache`)
  if Rails.root.join("tmp/caching-dev.txt").exist?
    config.action_controller.perform_caching = true
    config.action_controller.enable_fragment_cache_logging = true
    config.public_file_server.headers = { "Cache-Control" => "public, max-age=#{2.days.to_i}" }
  else
    config.action_controller.perform_caching = false
  end

  # Use memory store for caching (or solid_cache_store for testing Solid Cache)
  config.cache_store = :memory_store

  # Action Mailer settings (for Devise :recoverable)
  config.action_mailer.perform_caching = false
  config.action_mailer.raise_delivery_errors = false
  config.action_mailer.perform_deliveries = true
  config.action_mailer.default_url_options = AppHost.mailer_url_options
  
  # Use letter_opener for local email preview
  config.action_mailer.delivery_method = :letter_opener
  config.action_mailer letter_opener_settings: { location: Rails.root.join('tmp/letter_opener') }
  
  # Uncomment below for actual Gmail SMTP (requires SMTP_PASSWORD in .env)
  # config.action_mailer.delivery_method = :smtp
  # config.action_mailer.smtp_settings = {
  #   address: "smtp.gmail.com",
  #   port: 587,
  #   user_name: ENV['SMTP_USERNAME'],
  #   password: ENV['SMTP_PASSWORD'],
  #   authentication: "plain",
  #   enable_starttls: true
  # }

  # Workflow notifications config
  config.workflow_notifications_enabled = true
  config.sms_notifications_enabled = false

  # Log deprecation notices
  config.active_support.deprecation = :log

  # Enable view annotations
  config.action_view.annotate_rendered_view_with_filenames = true

  # Raise errors for missing callback actions
  config.action_controller.raise_on_missing_callback_actions = false

  # Enable detailed logging
  config.log_level = :debug

  # Enable live reloading for views and assets
  config.file_watcher = ActiveSupport::FileUpdateChecker

  AppHost.allowed_hosts.each { |allowed| config.hosts << allowed }
  config.host_authorization = { exclude: ->(request) { request.path == "/up" } }

  config.active_storage.service = :local

  # Optional: Enable Solid Cache for testing
  # config.cache_store = :solid_cache_store
end
