class Settings::ReinspectionFeesController < ApplicationController
  before_action :authenticate_user!
  before_action :require_admin_or_manager
  before_action :set_reinspection_fee, only: [:edit, :update, :destroy]

  def index
    @reinspection_fees = ReinspectionFee.all.order(:inspection_type)
  end

  def new
    @reinspection_fee = ReinspectionFee.new
  end

  def create
    @reinspection_fee = ReinspectionFee.new(reinspection_fee_params)
    if @reinspection_fee.save
      redirect_to settings_reinspection_fees_path, notice: 'Reinspection fee created successfully.'
    else
      render :new
    end
  end

  def edit
  end

  def update
    if @reinspection_fee.update(reinspection_fee_params)
      redirect_to settings_reinspection_fees_path, notice: 'Reinspection fee updated successfully.'
    else
      render :edit
    end
  end

  def destroy
    @reinspection_fee.destroy
    redirect_to settings_reinspection_fees_path, notice: 'Reinspection fee deleted.'
  end

  private

  def set_reinspection_fee
    @reinspection_fee = ReinspectionFee.find(params[:id])
  end

  def reinspection_fee_params
    params.require(:reinspection_fee).permit(
      :inspection_type, :permit_type, :base_fee, :second_fee, :third_fee, :is_active
    )
  end

  def require_admin_or_manager
    unless current_user&.admin? || current_user&.has_role?('Manager')
      redirect_to root_path, alert: 'Access denied.'
    end
  end
end
