class Settings::CertificateFeesController < ApplicationController
  before_action :authenticate_user!
  before_action :require_admin_or_manager
  before_action :set_certificate_fee, only: [:edit, :update, :destroy]

  def index
    @certificate_fees = CertificateFee.all.order(:certificate_type)
  end

  def new
    @certificate_fee = CertificateFee.new
  end

  def create
    @certificate_fee = CertificateFee.new(certificate_fee_params)
    if @certificate_fee.save
      redirect_to settings_certificate_fees_path, notice: 'Certificate fee created successfully.'
    else
      render :new
    end
  end

  def edit
  end

  def update
    if @certificate_fee.update(certificate_fee_params)
      redirect_to settings_certificate_fees_path, notice: 'Certificate fee updated successfully.'
    else
      render :edit
    end
  end

  def destroy
    @certificate_fee.destroy
    redirect_to settings_certificate_fees_path, notice: 'Certificate fee deleted.'
  end

  private

  def set_certificate_fee
    @certificate_fee = CertificateFee.find(params[:id])
  end

  def certificate_fee_params
    params.require(:certificate_fee).permit(
      :certificate_type, :fee, :is_active
    )
  end

  def require_admin_or_manager
    unless current_user&.admin? || current_user&.has_role?('Manager')
      redirect_to root_path, alert: 'Access denied.'
    end
  end
end
