class Contractors::PasswordsController < Devise::PasswordsController
  # Skip user authentication for contractor controllers
  skip_before_action :authenticate_any!, only: [:new, :create, :edit, :update], raise: false
  skip_before_action :authenticate_user!, only: [:new, :create, :edit, :update], raise: false
  layout 'sessions', only: [:new, :edit]

  # Override authenticate_user! to do nothing for contractor controllers
  def authenticate_user!
    # Do nothing for contractor controllers
  end

  protected

  def after_resetting_password_path_for(resource)
    contractor_dashboard_path
  end

  def after_sending_reset_password_instructions_path_for(resource_name)
    new_contractor_session_path
  end
end