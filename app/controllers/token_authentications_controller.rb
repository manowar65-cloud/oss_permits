class TokenAuthenticationsController < ApplicationController
  before_action :authenticate_user!
  before_action :require_admin

  def create
    @user = User.find(params[:user_id])
    authorize! :manage, @user
    redirect_to edit_user_registration_path(@user)
  end

  def destroy
    @user = User.find(params[:id])
    authorize! :manage, @user
    @user.authentication_token = nil
    @user.save
    redirect_to edit_user_registration_path(@user)
  end

  private

  def require_admin
    redirect_to root_path unless current_user&.admin?
  end
end
