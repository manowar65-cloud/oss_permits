class Contractors::RegistrationsController < Devise::RegistrationsController
  skip_before_action :authenticate_any!, raise: false
  skip_before_action :require_no_authentication, only: [:new, :create]
  layout 'sessions', only: [:new, :edit]

  before_action :configure_permitted_parameters, if: :devise_controller?

  def new
    self.resource = pending_contractor_for_password_setup
    unless resource
      flash[:alert] = "Please use the login form to access your account."
      redirect_to new_contractor_session_path and return
    end
    @contractor = resource
  end

  def create
    self.resource = pending_contractor_for_password_setup
    unless resource
      flash[:alert] = "Please use the login form to access your account."
      redirect_to new_contractor_session_path and return
    end

    resource.assign_attributes(sign_up_params)
    if resource.save
      session.delete(:pending_contractor_id)
      set_flash_message! :notice, :updated
      sign_up(resource_name, resource)
      respond_with resource, location: after_sign_up_path_for(resource)
    else
      clean_up_passwords resource
      set_minimum_password_length
      respond_with resource
    end
  end

  def update
    self.resource = pending_contractor_for_password_setup
    unless resource
      render plain: "Unauthorized", status: :unauthorized
      return
    end

    resource.password = params.dig(:contractor, :password)
    resource.password_confirmation = params.dig(:contractor, :password_confirmation)

    if resource.save
      session.delete(:pending_contractor_id)
      set_flash_message! :notice, :updated
      sign_in(resource)
      respond_with resource, location: after_update_path_for(resource)
    else
      clean_up_passwords resource
      set_minimum_password_length
      respond_with resource
    end
  end

  protected

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [:email, :password, :password_confirmation])
    devise_parameter_sanitizer.permit(:account_update, keys: [:email, :password, :password_confirmation])
  end

  def pending_contractor_for_password_setup
    contractor = Contractor.find_by(id: session[:pending_contractor_id])
    return unless contractor&.online_access? && contractor.encrypted_password.blank?

    contractor
  end

  def build_resource(hash = {})
    self.resource = pending_contractor_for_password_setup || Contractor.new(hash)
  end

  def after_sign_up_path_for(resource)
    contractor_dashboard_path
  end

  def after_update_path_for(resource)
    contractor_dashboard_path
  end
end