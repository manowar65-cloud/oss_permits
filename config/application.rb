# config/application.rb
require_relative "boot"
require_relative "app_host"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_view/railtie"
require "geocoder"
require "active_storage/engine"


Bundler.require(*Rails.groups)

module Permits
  class Application < Rails::Application
    config.load_defaults 8.0
    config.autoload_lib(ignore: %w[assets tasks])
    config.time_zone = "Central Time (US & Canada)"
    config.i18n.fallbacks = true
    config.autoload_paths << Rails.root.join('app/lib')
    config.eager_load_paths << Rails.root.join('app/lib')
    config.active_job.queue_adapter = :solid_queue
    config.action_mailer.default_url_options = AppHost.mailer_url_options
    config.generators.system_tests = nil
    config.active_support.message_verifier_digest = :sha256
    config.filter_parameters += [:password] # Filter sensitive params
  end
end