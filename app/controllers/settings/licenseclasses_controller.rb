class Settings::LicenseclassesController < ApplicationController
  before_action :authenticate_user!
  before_action :require_admin_or_manager
  before_action :set_licenseclass, only: [:edit, :update, :destroy]

  def index
    Licenseclass.seed_catalog!
    @licenseclasses = Licenseclass.coded.order(:trade, :state, :code)
  end

  def new
    @licenseclass = Licenseclass.new(state: "MA", slot: "both", trade: "Electric")
  end

  def create
    @licenseclass = Licenseclass.new(licenseclass_params)
    @licenseclass.code = @licenseclass.code.to_s.strip.upcase
    if @licenseclass.save
      redirect_to settings_licenseclasses_path, notice: "License class #{@licenseclass.code} added."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    attrs = licenseclass_params
    if @licenseclass.in_use?
      attrs = attrs.except(:code, :trade, :state, :slot)
    else
      attrs[:code] = attrs[:code].to_s.strip.upcase if attrs[:code].present?
    end

    if @licenseclass.update(attrs)
      redirect_to settings_licenseclasses_path, notice: "License class updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    if @licenseclass.in_use?
      redirect_to settings_licenseclasses_path, alert: "Cannot delete #{@licenseclass.code}: it is used on a contractor or permit."
      return
    end

    @licenseclass.destroy
    redirect_to settings_licenseclasses_path, notice: "License class deleted."
  end

  private

  def set_licenseclass
    @licenseclass = Licenseclass.find(params[:id])
  end

  def licenseclass_params
    params.require(:licenseclass).permit(:code, :Name, :description, :trade, :state, :slot)
  end

  def require_admin_or_manager
    unless current_user&.admin? || current_user&.has_role?("Manager")
      redirect_to root_path, alert: "Access denied."
    end
  end
end
