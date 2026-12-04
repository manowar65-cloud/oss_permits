# Capybara configuration and helpers for feature tests
# Provides browser simulation and page interaction helpers

require 'capybara/rails'
require 'capybara/rspec'

# Configure Capybara
Capybara.configure do |config|
  config.default_driver = :rack_test
  config.javascript_driver = :selenium_chrome_headless
  config.default_max_wait_time = 5
  config.server = :webrick
end

# Custom Capybara matchers and helpers
module CapybaraHelpers
  def fill_in_form_with_valid_data
    fill_in 'Permit Number', with: 'BP2024-0001'
    fill_in 'Applicant Name', with: 'John Doe'
    fill_in 'Address', with: '123 Main St'
    fill_in 'City', with: 'Springfield'
    fill_in 'State', with: 'MA'
    fill_in 'ZIP Code', with: '01101'
  end

  def sign_in_with(email, password = 'password123')
    visit new_user_session_path
    fill_in 'Email', with: email
    fill_in 'Password', with: password
    click_button 'Sign In'
  end

  def expect_page_to_have_permit_info(permit)
    expect(page).to have_content(permit.permit_number)
    expect(page).to have_content(permit.applicant_name)
    expect(page).to have_content(permit.address)
  end

  def expect_flash_message(message)
    within('.flash') do
      expect(page).to have_content(message)
    end
  end
end

# Include helpers in feature tests
RSpec.configure do |config|
  config.include CapybaraHelpers, type: :feature
  config.include CapybaraHelpers, type: :system
end