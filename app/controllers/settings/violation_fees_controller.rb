class Settings::ViolationFeesController < ApplicationController
  before_action :authenticate_user!
  before_action :require_admin_or_manager
  before_action :set_violation_fee, only: [:edit, :update, :destroy]

  def index
    @violation_fees = ViolationFee.all.order(:issue_name)
  end

  def new
    @violation_fee = ViolationFee.new
  end

  def create
    @violation_fee = ViolationFee.new(violation_fee_params)
    if @violation_fee.save
      redirect_to settings_violation_fees_path, notice: 'Violation fee created successfully.'
    else
      render :new
    end
  end

  def edit
  end

  def update
    if @violation_fee.update(violation_fee_params)
      redirect_to settings_violation_fees_path, notice: 'Violation fee updated successfully.'
    else
      render :edit
    end
  end

  def destroy
    @violation_fee.destroy
    redirect_to settings_violation_fees_path, notice: 'Violation fee deleted.'
  end

  private

  def set_violation_fee
    @violation_fee = ViolationFee.find(params[:id])
  end

  def violation_fee_params
    params.require(:violation_fee).permit(
      :issue_name, :first_offense_fee, :recurrence, :recurrence_fee,
      :max_daily_fee, :max_monthly_fee, :is_active, :effective_date, :expiration_date
    )
  end

  def require_admin_or_manager
    unless current_user&.admin? || current_user&.has_role?('Manager')
      redirect_to root_path, alert: 'Access denied.'
    end
  end
end
