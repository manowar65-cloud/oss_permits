# This file is copied to spec/ when you run 'rails generate rspec:install'
ENV["RAILS_ENV"] ||= 'test'
require File.expand_path("../../config/environment", __FILE__)

# Test Coverage - Moved to rails_helper.rb to avoid conflicts

require 'rspec/rails'
# require 'factory_bot'  # Moved to rails_helper.rb
# require 'database_cleaner'  # Moved to rails_helper.rb
require 'capybara/rails'
require 'shoulda/matchers'

# Load factories
# FactoryBot.find_definitions

# Requires supporting ruby files with custom matchers and macros, etc,
# in spec/support/ and its subdirectories.
Dir[Rails.root.join("spec/support/**/*.rb")].each {|f| require f}

RSpec.configure do |config|
  # == Mock Framework
  config.mock_with :rspec

  # Remove this line if you're not using ActiveRecord or ActiveRecord fixtures
  config.fixture_paths = ["#{::Rails.root}/spec/fixtures"]

  # Use DatabaseCleaner instead of transactional fixtures
  config.use_transactional_fixtures = false

  # Include FactoryBot syntax methods
  config.include FactoryBot::Syntax::Methods

  # Include Devise test helpers
  config.include Devise::Test::ControllerHelpers, type: :controller
  config.include Devise::Test::IntegrationHelpers, type: :request
  config.include Warden::Test::Helpers, type: :feature

  # Shoulda Matchers configuration
  Shoulda::Matchers.configure do |config|
    config.integrate do |with|
      with.test_framework :rspec
      with.library :rails
    end
  end



  # Clean up Warden after each test
  config.after(:each, type: :feature) do
    Warden.test_reset!
  end

  # Configure Capybara
  Capybara.default_driver = :rack_test
  Capybara.javascript_driver = :selenium_firefox_headless
  Capybara.default_max_wait_time = 10

  # Register Firefox headless driver
  Capybara.register_driver :selenium_firefox_headless do |app|
    options = Selenium::WebDriver::Firefox::Options.new
    options.add_argument('--headless')
    options.add_argument('--no-sandbox')
    options.add_argument('--disable-dev-shm-usage')
    options.add_argument('--disable-gpu')
    Capybara::Selenium::Driver.new(app, browser: :firefox, options: options)
  end

  # Infer spec type from file location
  config.infer_spec_type_from_file_location!

  # Filter lines from Rails gems in backtraces
  config.filter_rails_from_backtrace!

  # Allow focus on specific tests
  config.filter_run_when_matching :focus

  # Run tests in random order
  config.order = :random

  # Seed random order
  Kernel.srand config.seed
end

