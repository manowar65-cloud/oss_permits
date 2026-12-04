class AdminController < ApplicationController
  before_action :authenticate_user!
  
  def account
    @user = current_user
    render 'admin/account'
  end
end