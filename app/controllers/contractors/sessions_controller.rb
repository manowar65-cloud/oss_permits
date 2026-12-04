class Contractors::SessionsController < Devise::SessionsController
  # Skip authentication for contractor controllers
  skip_before_action :authenticate_any!, :require_no_authentication, only: [:new, :create, :destroy], raise: false
  layout 'sessions'

  def destroy
    Rails.logger.debug "Contractors::SessionsController: destroy called with method: #{request.method}"
    super
  end

  def require_no_authentication
    # Allow multiple sessions for contractors
    # Don't call super to avoid conflicts with ApplicationController
  end

  # Custom contractor session controller
  before_action :check_online_access, only: [:create]

  protected

  def check_online_access
    email = params[:contractor][:email]
    Rails.logger.debug "Contractors::SessionsController: Checking online access for email: #{email}"

    contractor = Contractor.find_by(Email: email)
    Rails.logger.debug "Contractors::SessionsController: Found contractor: #{contractor&.id} - #{contractor&.Name}"

    if contractor.nil?
      Rails.logger.debug "Contractors::SessionsController: No contractor found with email: #{email}"
      flash[:alert] = "No contractor found with that email address."
      redirect_to new_contractor_session_path and return
    end

    unless contractor.online_access?
      Rails.logger.debug "Contractors::SessionsController: Contractor #{contractor.id} does not have online access"
      flash[:alert] = "This contractor account does not have online access enabled. Please contact the building department."
      redirect_to new_contractor_session_path and return
    end

    # If contractor exists but doesn't have a password, redirect to registration
    if contractor.encrypted_password.blank?
      session[:pending_contractor_id] = contractor.id
      flash[:notice] = "Please create a password for your account to continue."
      redirect_to new_contractor_registration_path and return
    end

    Rails.logger.debug "Contractors::SessionsController: Contractor #{contractor.id} passed all checks"
  end

  # Contractor authentication is handled in the Contractor model via find_for_database_authentication

   def after_sign_in_path_for(resource)
     Rails.logger.debug "Contractors::SessionsController: after_sign_in_path_for called for contractor: #{resource&.id} - #{resource&.Name}"
     Rails.logger.debug "Contractors::SessionsController: Redirecting contractors to contractor_dashboard_path"

     # Ensure session has contractor_id for reliable current_contractor lookup
     session[:contractor_id] = resource.id

     # Redirect contractors to their dedicated dashboard
     contractor_dashboard_path
   end

  def after_sign_out_path_for(resource)
    Rails.logger.debug "Contractors::SessionsController: after_sign_out_path_for called"
    new_contractor_session_path
  end


end