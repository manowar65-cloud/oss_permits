# app/controllers/users_controller.rb
class UsersController < ApplicationController
  include Pagy::Backend
  before_action :authenticate_user!
  before_action :require_admin!, only: [:index, :new, :create]

  def index
    @pagy, @users = pagy(User.where.not(id: current_user.id), items: 10)
    @roles = Role.order(:name)
    respond_to do |format|
      format.html
      format.xml { render xml: @users }
    end
  end

  def show
    if params[:id] == "sign-in" && mobile_device?
      redirect_to new_user_session_path(mobile: params[:mobile]) and return
    end

    @user = User.find(params[:id])
    unless current_user.admin? || @user == current_user
      redirect_to root_path, alert: "You don't have permission to view this user." and return
    end

    @roles = Role.order(:name)
    respond_to do |format|
      format.html
      format.xml { render xml: @user }
    end
  end

  def new
    @user = User.new
    @roles = Role.order(:name)
    respond_to do |format|
      format.html
      format.xml { render xml: @user }
    end
  end

  def edit
    @user = User.find(params[:id])
    @roles = Role.order(:name)

    # Only admins can edit other users' profiles
    unless current_user.admin? || @user == current_user
      redirect_to root_path, alert: "You don't have permission to edit this user." and return
    end
  end

  def create
    @user = User.new(user_params)
    @roles = Role.order(:name)
    respond_to do |format|
      if @user.save
        flash[:notice] = "User was successfully created."
        format.html { redirect_to user_path(@user) }
        format.xml { render xml: @user, status: :created, location: @user }
      else
        flash[:error] = "We couldn't create that account."
        format.html { render action: "new" }
        format.xml { render xml: @user.errors, status: :unprocessable_content }
      end
    end
  end

  def rotate_ics_feed_token
    @user = User.find(params[:id])
    unless current_user.admin? || @user == current_user
      redirect_to root_path, alert: "You don't have permission to reset this calendar link." and return
    end

    @user.rotate_ics_feed_token!
    redirect_to user_path(@user), notice: "Calendar subscribe link was reset. Re-add it in Outlook or Apple Calendar."
  end

  def update
    @user = User.find(params[:id])
    @roles = Role.order(:name)

    # Only admins can update other users' profiles
    unless current_user.admin? || @user == current_user
      redirect_to root_path, alert: "You don't have permission to update this user." and return
    end

    respond_to do |format|
      if @user.update(user_params)
        flash[:notice] = "User was successfully updated."
        format.html  { redirect_to user_path(@user) }
        format.xml { head :ok }
      else
        format.html { render action: "edit" }
        format.xml { render xml: @user.errors, status: :unprocessable_content }
      end
    end
  end

  private

  def require_admin!
    unless current_user&.admin?
      redirect_to root_path, alert: "You don't have permission to manage users."
    end
  end

  def user_params
    base_params = [:name, :title, :password, :password_confirmation, :email]
    admin_params = [:admin, roles: []]
    permitted = base_params
    permitted += admin_params if current_user.admin?
    user_params = params.require(:user).permit(permitted)
    user_params.delete(:password) if user_params[:password].blank?
    user_params.delete(:password_confirmation) if user_params[:password_confirmation].blank?
    user_params
  end
end