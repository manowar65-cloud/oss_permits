# Devise test helpers and macros
# Provides authentication helpers for controller and feature tests

module DeviseTestHelpers
  def sign_in_user(user = nil)
    user ||= create(:user)
    sign_in user
    user
  end

  def sign_in_admin
    admin = create(:user, :admin)
    sign_in admin
    admin
  end

  def sign_in_inspector
    inspector = create(:user, :inspector)
    sign_in inspector
    inspector
  end

  def sign_in_manager
    manager = create(:user, :manager)
    sign_in manager
    manager
  end

  def sign_in_contractor
    contractor = create(:user, :contractor)
    sign_in contractor
    contractor
  end
end

# Include helpers in RSpec configuration
RSpec.configure do |config|
  config.include DeviseTestHelpers
end