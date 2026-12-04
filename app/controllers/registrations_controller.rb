class RegistrationsController < Devise::RegistrationsController
  skip_before_action :authenticate_any!, raise: false
  skip_before_action :authenticate_user!, raise: false
  before_action :authenticate_user!, only: [:token]
  layout 'application', only: [:edit]
  
  def create
    build_resource(sign_up_params)  # Now uses the configured sanitizer
    resource.roles = ["Online"]
    resource.title = "Contractor"
    if resource.save
      if resource.active_for_authentication?
        set_flash_message! :notice, :signed_up
        sign_in(resource_name, resource)
        respond_with resource, location: after_sign_up_path_for(resource)
      else
        set_flash_message! :notice, :signed_up_but_inactive, reason: resource.inactive_message.to_s
        expire_data_after_sign_in!
        respond_with resource, location: after_inactive_sign_up_path_for(resource)
      end
    else
      clean_up_passwords(resource)
      set_flash_message! :alert, :not_saved if resource.errors.any?
      respond_with resource
    end
  end

  def token
    unless current_user&.admin?
      redirect_to root_path, alert: "Admin access required." and return
    end

    @user = User.find_by(id: params[:user_id])
    if @user
      @user.update(auth_token: SecureRandom.hex(10))
      redirect_to edit_user_registration_path(@user), notice: "Token reset."
    else
      redirect_to root_path, alert: "User not found."
    end
  end

  protected

  def after_sign_up_path_for(resource)
    root_path
  end

  def after_update_path_for(resource)
    root_path
  end

  def after_inactive_sign_up_path_for(resource)
    new_user_session_path
  end
end