class ContractorsController < ApplicationController
  include Pagy::Backend
  before_action :authenticate_user!, except: [:lookup]
  before_action :set_contractor, only: [:show, :edit, :update, :destroy]
  before_action :require_staff_writer!, only: [:new, :create, :edit, :update, :destroy]
  before_action :load_license_lookups, only: [:index, :show, :new, :edit, :create, :update]

  helper_method :sort_column, :sort_direction

  def sort_direction
    %w[asc desc].include?(params[:direction]) ? params[:direction] : "asc"
  end

  def sort_column
    Contractor.column_names.include?(params[:sort]) ? params[:sort] : "Entry_Date"
  end

  def index
    # Get search parameters
    license_class = params[:LicenseClass]
    search_by = params[:search_by]
    search_value = params[:LicenseNumber] # This field is used for the search value regardless of search_by type
    sort = params[:sort] || "LicenseNumber ASC"
    page = params[:page]

    # Clean up license class parameter
    license_class = nil if license_class.blank? || license_class == "Select License Class"

    # Clean up search parameters
    search_by = nil if search_by.blank?
    search_value = nil if search_value.blank?

    slot = params[:select].to_s
    @select_for_permit = slot if user_signed_in? && %w[applicant licensee plumber building business].include?(slot)
    @permit_trades = Contractor.trades_for_permit(slot: @select_for_permit, trade: params[:trade])

    scope = Contractor.search(license_class, search_by, search_value, sort, trades: @permit_trades)

    @pagy, @contractors = pagy(scope, items: 30)

    respond_to do |format|
      format.html
      format.xml { render xml: @contractors }
    end
  end

  def show
    respond_to do |format|
      format.html
      format.xml { render xml: @contractor }
    end
  end

  def new
    @contractor = Contractor.new

    respond_to do |format|
      format.html
      format.xml { render xml: @contractor }
    end
  end

  def edit
  end

  def create
    @contractor = Contractor.new(contractor_params)

    respond_to do |format|
      if @contractor.save
        format.html { redirect_to @contractor, notice: "Contractor was successfully created." }
        format.xml { render xml: @contractor, status: :created, location: @contractor }
      else
        format.html { render :new, status: :unprocessable_content }
        format.xml { render xml: @contractor.errors, status: :unprocessable_content }
      end
    end
  end

  def update
    Rails.logger.debug "ContractorsController#update called"
    Rails.logger.debug "Raw params: #{params.inspect}"

    respond_to do |format|
      begin
        # Simple approach: just try to update and catch any errors
        if @contractor.update(params.require(:contractor).permit(:Name, :Address, :City, :State, :Zip, :LicenseClass, :LicenseNumber, :Security_License, :Email, :Firm, :Phone, :LicenseType, :Type, :Certificate, :Expiration_Date, :Online_Access,:Flag, :Problem))
          Rails.logger.debug "Contractor updated successfully"
          format.html { redirect_to @contractor, notice: "Contractor was successfully updated." }
          format.xml { head :ok }
        else
          Rails.logger.debug "Contractor update failed: #{@contractor.errors.full_messages}"
          format.html { render :edit, status: :unprocessable_content }
          format.xml { render xml: @contractor.errors, status: :unprocessable_content }
        end
      rescue => e
        Rails.logger.error "Error updating contractor: #{e.message}"
        Rails.logger.error "Error class: #{e.class}"
        Rails.logger.error "Backtrace: #{e.backtrace.join("\n")}"

        # Try to identify the specific field causing the issue
        if e.message.include?('collation')
          Rails.logger.error "Collation error detected - checking individual fields"
          params.require(:contractor).each do |key, value|
            Rails.logger.debug "Checking field #{key} = #{value}"
            begin
              test_contractor = Contractor.find(@contractor.id)
              test_contractor.send("#{key}=", value)
              test_contractor.save
              Rails.logger.debug "#{key} is OK"
            rescue => field_error
              Rails.logger.error "#{key} caused error: #{field_error.message}"
            end
          end
        end

        format.html { render :edit, status: :unprocessable_content }
        format.xml { render xml: @contractor.errors, status: :unprocessable_content }
      end
    end
  end

  def destroy
    @contractor.destroy
    respond_to do |format|
      format.html { redirect_to contractors_path, notice: "Contractor was successfully deleted.", status: :see_other }
      format.turbo_stream { redirect_to contractors_path }
      format.xml { head :ok }
    end
  end

  def lookup
    license_number = params[:license_number]
    license_class = params[:license_class]

    contractor = Contractor.find_for_permit_lookup(license_number, license_class)

    respond_to do |format|
      format.json do
        if contractor
          render json: {
            found: true,
            contractor: {
              id: contractor.id,
              name: contractor.Name,
              firm: contractor.Firm,
              phone: contractor.Phone,
              email: contractor.Email,
              address: contractor.Address,
              city: contractor.City,
              state: contractor.State,
              zip: contractor.Zip,
              license_number: contractor.LicenseNumber,
              license_class: contractor.LicenseClass
            }
          }
        else
          render json: { found: false }
        end
      end
    end
  end

  private

  def set_contractor
    @contractor = Contractor.find(params[:id])
    Rails.logger.debug "Found contractor: #{@contractor.inspect}"
    Rails.logger.debug "Contractor class: #{@contractor.class}"
    Rails.logger.debug "Contractor connection: #{Contractor.connection.inspect}"
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "Contractor not found: #{e.message}"
    redirect_to contractors_path, alert: "Contractor not found."
  end

  def require_staff_writer!
    action = case action_name
             when "new", "create" then :create
             when "destroy" then :destroy
             else :update
             end
    return if can?(action, @contractor || Contractor)

    redirect_to contractors_path, alert: "You don't have permission to change contractor records."
  end

  def load_license_lookups
    if Licenseclass.column_names.include?("code") && !Licenseclass.exists?(code: "A1", slot: "business")
      Licenseclass.seed_catalog!
    end
    @permit_trades ||= Contractor.trades_for_permit(slot: params[:select], trade: params[:trade])
    scope = Licenseclass.coded.order(:state, :trade, :code)
    @licenseclasses = scope.where.not(slot: "business").to_a
    @licenseclasses = scope.to_a if @licenseclasses.empty?
    if @permit_trades.present?
      trade_classes = scope.where(trade: @permit_trades).where.not(slot: "business").to_a
      @licenseclasses = trade_classes if trade_classes.any?
    end
    @business_licenseclasses = scope.where(slot: "business").to_a
    @licensetypes = Licensetype.order(:Name).to_a rescue []
  end

  def contractor_params
    params.require(:contractor).permit(
      :LicenseNumber, :LicenseClass, :Firm, :Name, :Address, :City, :State, :Zip,
      :Phone, :Fax, :Email, :Security_License, :Online_Access, :created_at, :updated_at,
      :LicenseType, :Expiration_Date, :Certificate, :Type, :Flag, :Problem,
      :BusinessLicenseClass, :BusinessLicenseNumber
    )
  end
end