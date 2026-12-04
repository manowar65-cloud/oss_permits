# frozen_string_literal: true

class PreferencesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_user

  def show
  end

  def update
    if @user.update(user_params)
      flash[:notice] = "Preferences updated successfully."
      redirect_to preferences_path
    else
      render :show, status: :unprocessable_entity
    end
  end

  private

  def set_user
    @user = current_user
  end

  def user_params
    params.require(:user).permit(:work_start_hour, :work_end_hour, :work_days, :slot_duration_minutes)
  end
end