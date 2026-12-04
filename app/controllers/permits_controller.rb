# app/controllers/permits_controller.rb
class PermitsController < ApplicationController
  include Pagy::Backend

  before_action :authenticate_any!
  before_action :check_contractor_permit_access, only: [:show, :edit]
  before_action :setup_form_variables, only: [:new, :edit, :show]

  helper_method :sendtoscreen, :receipt, :application,
                :electric_sort_column, :sort_direction,
                :building_sort_column, :plumbing_sort_column, :gas_sort_column

  # ──────────────────────────────────────────────
  # Sorting helpers
  # ──────────────────────────────────────────────
  def sort_direction
    %w[asc desc].include?(params[:direction]) ? params[:direction] : "asc"
  end

  def electric_sort_column
    Electric.column_names.include?(params[:sort_2]) ? params[:sort_2] : "Entry_Date"
  end

  def building_sort_column
    Building.column_names.include?(params[:sort]) ? params[:sort] : "Entry_Date"
  end

  def plumbing_sort_column
    Plumbing.column_names.include?(params[:sort]) ? params[:sort] : "Entry_Date"
  end

  def gas_sort_column
    Plumbing.column_names.include?(params[:sort]) ? params[:sort] : "Entry_Date"
  end

  def plumbing_gas_sort_column
    plumbing_sort_column
  end

  def index
    @permit_type = params[:Permit_Type] || "Electric"

    Rails.logger.debug "PermitsController#index - contractor_signed_in?: #{contractor_signed_in?}"
    Rails.logger.debug "PermitsController#index - current_contractor: #{current_contractor&.id} - #{current_contractor&.Name}"
    Rails.logger.debug "PermitsController#index - current_contractor LicenseType: #{current_contractor&.LicenseType}"
    Rails.logger.debug "PermitsController#index - params[:contractor_id]: #{params[:contractor_id]}"

    if params[:contractor_id].present?
      contractor = Contractor.find_by(id: params[:contractor_id])
      if contractor && contractor.LicenseType.present?
        @permit_type = case contractor.LicenseType
                       when "Electric"     then "Electric"
                       when "Plumbing"     then "Plumbing"
                       when "Building"     then "Building"
                       when "Plumbing/Gas" then "Plumbing/Gas"
                        else "Electric"
                        end
      end
    elsif contractor_signed_in? && params[:Permit_Type].blank? && dashboard_index_filter?
      @permit_type = helpers.contractor_dashboard_permit_type
    end

    Rails.logger.debug "PermitsController#index - Final permit_type: #{@permit_type}"

    @model = case @permit_type
             when "Electric"                then Electric
             when "Building"                then Building
             when "Plumbing", "Gas", "Plumbing/Gas" then Plumbing
             else Electric
             end

    scope = @model
    scope = apply_plumbing_or_gas_type(scope, @permit_type)

    if params[:open] == "1"
      scope = scope.where.not("Permit LIKE ?", "APP%").where.not(status: ContractorPermitQuery::CLOSED_STATUSES)
    end

    status_code = {
      "draft" => 0, "submitted" => 1, "under_review" => 2, "request_info" => 3,
      "approved" => [4, 8], "payment_required" => [4, 8], "paid" => 9, "issued" => 10
    }[params[:status].to_s]
    scope = scope.where(status: status_code) if status_code
    first_status = Array(status_code).first
    scope = scope.where("Permit LIKE ?", "APP%") if first_status && first_status < 10

    if contractor_signed_in? && dashboard_index_filter?
      scope = contractor_owned_index_scope(scope, @permit_type)
    end

    if params[:Map_Lot].present?
      scope = scope.where("Parcel = ?", params[:Map_Lot])
    else
      scope = scope.search(
        params[:from],
        params[:to],
        params[:view],
        params[:search_by],
        params[:search],
        params[:search_by2],
        params[:search2],
        params[:search3],
        params[:page],
        "#{send("#{@permit_type.downcase.gsub('/', '_')}_sort_column")} #{sort_direction}",
        params[:sort_2]
      )
    end

    # Handle PDF and CSV exports early (Prawn — no wkhtmltopdf)
    if search_pdf_request?
      records = scope.limit(500).to_a
      send_search_pdf(
        "#{@permit_type} Permits",
        %w[Permit Parcel Street Owner Description Fee],
        records.map { |p|
          [p.Permit, p.Parcel, "#{p.Street_Number} #{p.Street_Name}".strip, p.Owner, p.Description, p.Fee]
        },
        filename: "permits-#{@permit_type.to_s.parameterize}-#{Date.today}.pdf"
      )
      return
    end

    if params[:view] == "CSV"
      cols = %w[Parcel Permit Street_Number Street_Name Description Fee Payment_Date Check_Number]
      csv_data = convert_to_csv(scope, cols, "#{@permit_type} Permits – #{Date.today}")
      send_data csv_data,
                filename:    "permits-#{@permit_type.downcase}-#{Date.today}.csv",
                type:        "text/csv",
                disposition: "attachment"
      return
    end

    # Normal HTML view
    respond_to do |format|
      format.html do
        @pagy, @permits = pagy(scope, items: 20)
       

        render :index
      end
    end
  end

  def show
    @permit_type = params[:Permit_Type]
    @permit = find_permit_by_type(params[:id], @permit_type)
    authorize! :read, @permit
    @disable = true
    @usegroups = Usegroup.all.order(:usegroup) if @permit_type == "Building"

    @attachments = @permit.try(:attachments) || []
    @docs = @permit.try(:documents) || []
    @inspections = @permit.try(:inspections) || []
    @cofos = Cofo.where(Permit: @permit.Permit).to_a if @permit.try(:Permit)

    if @permit_type == "Building" && @permit.try(:Permit)
      @electric_permits = Electric.where(Building_Permit_Number: @permit.Permit).to_a
      @plumbing_permits = Plumbing.where(Building_Permit_Number: @permit.Permit).to_a
    end

    load_permit_licensees

    if @permit_type == "Building" && @permit.try(:Permit)
      electric_permit = @electric_permits.first
      if electric_permit && electric_permit.License_Number.present?
        @contractor2 = Contractor.find_for_permit_lookup(electric_permit.License_Number, electric_permit.License_Class)
      end
      if @contractor2.nil?
        plumbing_permit = @plumbing_permits.first
        if plumbing_permit && plumbing_permit.Plumber_License_Number.present?
          @contractor2 = Contractor.find_for_permit_lookup(plumbing_permit.Plumber_License_Number, plumbing_permit.Plumber_License_Type)
        end
      end
    end

  rescue ActiveRecord::RecordNotFound
    redirect_to permits_path, alert: "Permit not found."
  end

  def new
    @permit_type = params[:Permit_Type] || "Electric"
    @disable = false

    unless permit_started_from_parcel_or_building?
      redirect_to assessors_path, alert: permit_start_required_message
      return
    end

    case @permit_type
    when "Electric"
      @permit = Electric.new
    when "Building"
      @permit = Building.new
    when "Plumbing", "Gas", "Plumbing/Gas"
      @permit = Plumbing.new
      @permit.permitfixtures.build
      @plumbing_fixtures = Plumbingfixture.all.order(:Name)
    else
      redirect_to permits_path, alert: "Invalid permit type"
      return
    end

    @permit.Entry_Date = Date.today

    if params[:parcel].present?
      assessor = Assessor.find_by(ACCOUNT_NO: params[:parcel])
      if assessor
        @permit.Street_Number = assessor.STREET_NUMBER.to_i.to_s if assessor.STREET_NUMBER.present?
        @permit.Street_Name = assessor.STREET_NAME

        @permit.Parcel = assessor.ACCOUNT_NO
        assessor.apply_owner_mailing_to(@permit)
      end
    end

    apply_signed_in_contractor_to_new_permit

    building_id = params[:building_permit_id] || params[:BldPermit]
    if building_id.present? && %w[Electric Plumbing Gas Plumbing/Gas].include?(@permit_type)
      building = Building.find_by(id: building_id)
      if building
        @permit.Street_Number = building.Street_Number
        @permit.Street_Name = building.Street_Name
        @permit.Unit = building.Unit
        @permit.Owner = building.Owner
        @permit.Owner_Phone = building.Owner_Phone
        @permit.Parcel = building.Parcel
        @permit.Description = building.Description
        @permit.Fee = building.Fee
        @permit.Building_Cost = building.Building_Cost
        @permit.Building_Permit_Number = building.Permit
      end
    end

    @permit.created_by = current_user&.name || current_contractor&.Name
  end

  def create
    @permit_type = params[:Permit_Type]

    model_class = case @permit_type
                  when "Electric" then Electric
                  when "Building" then Building
                  when "Plumbing", "Gas" then Plumbing
                  else Electric
                  end

    authorize! :create, model_class

    case @permit_type
    when "Electric"
      @permit = Electric.new(electric_params)
      if params[:BldPermit].present?
        building = Building.find(params[:BldPermit])
        @permit.Building_Permit_Number = building.Permit
        @permit.Building_Cost = building.total_cost
      end
    when "Building"
      @permit = Building.new(building_params)
    when "Plumbing", "Gas", "Plumbing/Gas"
      @permit = Plumbing.new(plumbing_params)
    else
      redirect_to permits_path, alert: "Invalid permit type"
      return
    end

    base_number = newpermit("app")
    @permit.Permit = "APP#{base_number}" if base_number
    increment_app_counter if base_number

    @permit.created_by = current_user&.name || current_contractor&.Name

    if @permit.save
      redirect_to permit_path(id: @permit.id, Permit_Type: @permit_type),
                  notice: "Permit created successfully."
    else
      setup_form_variables
      render :new
    end
  end

  def edit
    @permit_type = params[:Permit_Type]
    @permit = find_permit_by_type(params[:id], @permit_type)
    authorize! :edit, @permit

    # Ensure fixtures are loaded for plumbing/gas permits
    @disable = false
    if @permit.respond_to?(:permitfixtures)
      @permit.permitfixtures.to_a
    end
    # Ensure buildinggroups are loaded for building permits
    if @permit.respond_to?(:buildinggroups)
      @permit.buildinggroups.to_a
    end
    # Always load plumbing fixtures for the form
    @plumbing_fixtures = Plumbingfixture.all.order(:Name)
    # Load use groups for building form
    @usegroups = Usegroup.all.order(:usegroup)

    load_permit_licensees
  end

  def update
    @permit_type = params[:Permit_Type]
    @permit = find_permit_by_type(params[:id], @permit_type)
    authorize! :update, @permit

    permitted_params_method = case @permit_type
                              when "Gas", "Plumbing/Gas", "Plumbing"
                                "plumbing_params"
                              else
                                "#{@permit_type.downcase}_params"
                              end
    if @permit.update(send(permitted_params_method))
      redirect_to permit_path(id: @permit.id, Permit_Type: @permit_type),
                  notice: "Permit updated successfully."
    else
      Rails.logger.error "Update FAILED: #{@permit.errors.full_messages}"
      setup_form_variables
      render :edit
    end
  end

  def destroy
    @permit_type = params[:Permit_Type]
    @permit = find_permit_by_type(params[:id], @permit_type)

    unless current_user&.admin?
      redirect_to permit_path(id: @permit.id, Permit_Type: @permit_type),
                  alert: "Only administrators can delete permits."
      return
    end

    if @permit.destroy
      redirect_to permits_path, notice: "Permit was successfully deleted."
    else
      redirect_to permit_path(id: @permit.id, Permit_Type: @permit_type),
                  alert: "Failed to delete permit."
    end
  end

  # ──────────────────────────────────────────────
  # Workflow actions
  # ──────────────────────────────────────────────
  def change_status
    @permit_type = params[:Permit_Type]
    @permit = find_permit_by_type(params[:id], @permit_type)
    authorize! :read, @permit

    @default_status = params[:submit] ? 'submitted' : nil

    @available_transitions = []
    if @permit.status == 0 # draft
      @available_transitions = ['submitted']
      @default_status ||= 'submitted'
    elsif @permit.status == 3 # request_info
      @available_transitions = ['under_review']
      @default_status ||= 'under_review'
    elsif user_signed_in?
      @available_transitions = ['draft', 'submitted', 'under_review', 'request_info', 'approved', 'payment_required', 'paid', 'issued', 'pending_inspection', 'inspection_scheduled', 'inspection_completed', 'closed', 'rejected', 'expired']
    end
  end

  def update_status
    @permit_type = params[:Permit_Type]
    @permit = find_permit_by_type(params[:id], @permit_type)
    authorize! :update, @permit

    new_status = params[:status]
    reason = params[:reason]

    contractor = contractor_signed_in? ? current_contractor : nil
    user = current_user if user_signed_in?

    if contractor
      Rails.logger.debug "Update Status - Contractor authenticated: #{contractor.id} - #{contractor.Name}, permit status: #{@permit.status}, new_status: #{new_status}"
      unless (@permit.status == 0 && new_status == 'submitted') || (@permit.status == 3 && new_status == 'under_review')
        flash[:alert] = "Contractors can only change status from Draft to Submitted or respond to Request for Info"
        redirect_to permit_path(id: @permit.id, Permit_Type: @permit_type) and return
      end
    elsif user_signed_in?
      unless current_user.staff_permit_reviewer?
        flash[:alert] = "You don't have permission to change permit status"
        redirect_to permit_path(id: @permit.id, Permit_Type: @permit_type) and return
      end
    else
      Rails.logger.debug "Update Status - No authentication found, redirecting to contractor login"
      flash[:alert] = "Please log in to change permit status"
      redirect_to new_contractor_session_path and return
    end
Rails.logger.debug "[STATUS CHANGE] current_user: #{current_user&.id.inspect}"
  Rails.logger.debug "[STATUS CHANGE] current_contractor: #{current_contractor&.id.inspect}"
  Rails.logger.debug "[STATUS CHANGE] changed_by value: #{(current_user || current_contractor)&.class&.name} (id: #{(current_user || current_contractor)&.id.inspect})"
    status_mapping = {
      'draft' => 0,
      'submitted' => 1,
      'under_review' => 2,
      'request_info' => 3,
      'approved' => 4,
      'pending_inspection' => 5,
      'inspection_scheduled' => 6,
      'inspection_completed' => 7,
      'payment_required' => 8,
      'paid' => 9,
      'issued' => 10,
      'closed' => 11,
      'rejected' => 12,
      'expired' => 13
    }

    new_status_value = status_mapping[new_status]
    old_status_value = @permit.status

    if new_status_value.nil?
      flash[:alert] = "Invalid status transition"
      redirect_to permit_path(id: @permit.id, Permit_Type: @permit_type) and return
    end

    begin
      event_method = determine_event_for_transition(@permit.status, new_status_value)
      bang = event_method && "#{event_method}!"
      if bang && @permit.respond_to?(bang)
        @permit.send(bang)
        @permit.save!
      elsif event_method && @permit.respond_to?(event_method)
        @permit.send(event_method)
        @permit.save!
      else
        @permit[:status] = new_status_value
        @permit.save!
      end
      @permit.capture_puller_snapshot! if new_status_value == 1 && @permit.respond_to?(:capture_puller_snapshot!)

      
      case new_status_value
      when 4 # approved
        if @permit.may_require_payment?
          @permit.require_payment!
          @permit.save!
        end
        new_status = "payment_required" if @permit.payment_required?
      when 9 # paid
        if @permit.may_issue?
          @permit.issue!
          @permit.save!
        end
      when 10 # issued
        if @permit.Permit.include?('APP') && (@permit.Approval == true || @permit.approval == true)
          old_permit = @permit.Permit
          new_permit = @permit.Permit.delete('APP')
          @permit.update_column(:Permit, new_permit)
          Rails.logger.info("Permit number changed on manual issuance: #{old_permit} -> #{new_permit}")
        end
      end

      if current_user || current_contractor
        @permit.send(
          :create_status_history,
          new_status,
          reason,
          (@permit.class.statuses.key(old_status_value) || :draft).to_s,
          current_user || current_contractor
        )
      end

      flash[:notice] = "Permit status updated to #{new_status.titleize}"
      redirect_to permit_path(id: @permit.id, Permit_Type: @permit_type)
    rescue AASM::InvalidTransition => e
      Rails.logger.error "Invalid status transition: #{e.message}"
      flash[:alert] = "Invalid status transition: #{e.message}"
      redirect_to permit_path(id: @permit.id, Permit_Type: @permit_type)
    rescue => e
      Rails.logger.error "Error updating permit status: #{e.message}"
      flash[:alert] = "Error updating permit status: #{e.message}"
      redirect_to permit_path(id: @permit.id, Permit_Type: @permit_type)
    end
  end

  def workflow_history
    @permit_type = params[:Permit_Type]
    @permit = find_permit_by_type(params[:id], @permit_type)
    authorize! :read, @permit
    @workflow_history = StatusHistory.deduplicated_for(@permit)
  end

  def reopen
    @permit_type = params[:Permit_Type]
    @permit = find_permit_by_type(params[:id], @permit_type)
    authorize! :read, @permit

    unless current_user&.staff_permit_reviewer?
      flash[:alert] = "You don't have permission to reopen this permit"
      redirect_to permit_path(id: @permit.id, Permit_Type: @permit_type) and return
    end

    unless @permit.may_reopen?
      flash[:alert] = "This permit cannot be reopened in its current status"
      redirect_to permit_path(id: @permit.id, Permit_Type: @permit_type) and return
    end

    begin
      @permit.reopen!
      @permit.save!
      flash[:notice] = "Permit has been reopened and returned to issued status"
      redirect_to permit_path(id: @permit.id, Permit_Type: @permit_type)
    rescue AASM::InvalidTransition => e
      Rails.logger.error "Invalid reopen transition: #{e.message}"
      flash[:alert] = "Cannot reopen permit: #{e.message}"
      redirect_to permit_path(id: @permit.id, Permit_Type: @permit_type)
    rescue => e
      Rails.logger.error "Error reopening permit: #{e.message}"
      flash[:alert] = "Error reopening permit: #{e.message}"
      redirect_to permit_path(id: @permit.id, Permit_Type: @permit_type)
    end
  end

  # ──────────────────────────────────────────────
  # Workflow transition helpers
  # ──────────────────────────────────────────────
  def determine_event_for_transition(current_status, target_status)
    transition_events = {
      [0, 1] => 'submit',
      [1, 2] => 'start_review',
      [2, 3] => 'request_info',
      [3, 2] => 'provide_info',
      [2, 4] => 'approve',
      [3, 4] => 'approve',
      [4, 8] => 'require_payment',
      [8, 9] => 'mark_paid',
      [9, 10] => 'issue',
      [10, 5] => 'schedule_inspection',
      [5, 6] => 'mark_inspection_scheduled',
      [6, 7] => 'complete_inspection',
      [7, 11] => 'close',
      [6, 5] => 'fail_inspection',
      [5, 7] => 'complete_inspection',
      [1, 12] => 'reject',
      [2, 12] => 'reject',
      [3, 12] => 'reject',
      [4, 12] => 'reject',
      [5, 12] => 'reject',
      [6, 12] => 'reject',
      [7, 12] => 'reject',
      [8, 12] => 'reject',
      [1, 13] => 'expire',
      [2, 13] => 'expire',
      [3, 13] => 'expire',
      [4, 13] => 'expire',
      [5, 13] => 'expire',
      [6, 13] => 'expire',
      [8, 13] => 'expire',
      [4, 5] => 'schedule_inspection',
      [4, 9] => 'mark_paid',
      [4, 10] => 'issue'
    }

    transition_events[[current_status, target_status]]
  end

  def status_to_event(status)
    case status
    when 'submitted' then 'submit'
    when 'under_review' then 'start_review'
    when 'pending_inspection' then 'request_inspection'
    when 'inspection_scheduled' then 'schedule_inspection'
    when 'inspection_completed' then 'complete_inspection'
    when 'approved' then 'approve'
    when 'rejected' then 'reject'
    when 'payment_required' then 'require_payment'
    when 'paid' then 'mark_paid'
    when 'issued' then 'issue'
    when 'expired' then 'expire'
    else
      raise "Unknown status: #{status}"
    end
  end

  def authenticate_contractor_for_status_actions
    unless user_signed_in? || contractor_signed_in?
      redirect_to new_contractor_session_path, alert: "Please log in to change permit status."
    end
  end
  # ──────────────────────────────────────────────
# Receipt generation (Electric)
# ──────────────────────────────────────────────
def electric_receipt
  @permit = Electric.find(params[:id])
  authorize! :read, @permit

  @permitnumber = Permitnumber.first

  # If still APP number, assign real permit number
  if @permit.Permit == 'APP'
    checkyear
    @permit.Permit = newpermit("electric")
    @permit.save!
    @permitnumber.increment!(:electricnumber)
    @permitnumber.save!
  end

  @contractorfirm = @permit.firm || @permit.licensee

  print_receipt(@permit, @contractorfirm, "Electrical Permit Receipt")
end

# ──────────────────────────────────────────────
# Receipt generation (Plumbing/Gas)
# ──────────────────────────────────────────────
def plumbing_receipt
  @permit = Plumbing.find(params[:id])
  authorize! :read, @permit

  @permitnumber = Permitnumber.first

  if @permit.Permit == 'APP'
    checkyear
    @permit.Permit = newpermit("plumbing")
    @permit.save!
    @permitnumber.increment!(:plumbingnumber)
    @permitnumber.save!
  end

  @contractor1 = @permit.plumber if @permit.Plumber_License_Number.to_i > 0 && @permit.Plumber_License_Type.present?

  print_receipt(@permit, @contractor1, "Plumbing/Gas Permit Receipt")
end

# ──────────────────────────────────────────────
# Receipt generation (Building)
# ──────────────────────────────────────────────
def building_receipt
  @permit = Building.find(params[:id])
  authorize! :read, @permit

  @contractorfirm = @permit.constructionsupervisor

  print_receipt(@permit, @contractorfirm, "Building Permit Receipt")
end

# ──────────────────────────────────────────────
# Generic receipt PDF generator (used by all receipt actions)
# ──────────────────────────────────────────────
def print_receipt(permit, contractor, type)
  authorize! :read, permit

  applicant = if contractor&.Firm? || contractor&.Name?
                "#{contractor.Name} #{contractor.Firm}"
              else
                permit.Owner
              end

  address = if contractor&.Address?
              "#{contractor.Address} #{contractor.City} #{contractor.Zip}"
            else
              "#{permit.Street_Number} #{permit.Street_Name}"
            end

  data = OfficePdf.record_receipt(
    title: type,
    record: permit,
    extra: { "Applicant" => applicant, "Mailing address" => address }
  )
  send_data data,
            filename: "Receipt_#{permit.Permit}_#{type.parameterize}.pdf",
            type: "application/pdf",
            disposition: "inline"
rescue StandardError => e
  Rails.logger.error "Receipt generation failed: #{e.message}"
  redirect_to permit_path(permit, Permit_Type: @permit_type),
              alert: "Failed to generate receipt: #{e.message}"
end

# ──────────────────────────────────────────────
# Application PDF generation (Electric)
# ──────────────────────────────────────────────
def electric_application
  @permit_type = "Electric"
  @permit = Electric.find(params[:id])
  authorize! :read, @permit

  @contractorfirm = @permit.firm || @permit.licensee

  doc = HexaPDF::Document.open(Rails.root.join("public", "electrical_permit.pdf").to_s)
  form = doc.acro_form
  if form
    if @contractorfirm
      Contractor.content_columns.each do |column|
        field_name = pdf_field_name(column.name)
        form.field_by_name(field_name)&.field_value = @contractorfirm.send(column.name).to_s
      end
    end

    Electric.content_columns.each do |column|
      field_name = pdf_field_name(column.name)
      form.field_by_name(field_name)&.field_value = @permit.send(column.name).to_s
    end

    form.field_by_name('Building?')&.field_value = "x" if @permit.Building_Permit_Number
    form.field_by_name('New_Service_Overhead')&.field_value = @permit.New_Service_Overhead ? "x" : ""
    form.field_by_name('Existing_Service_Overhead')&.field_value = @permit.Existing_Service_Overhead ? "x" : ""
    form.field_by_name('New_Service_Underground')&.field_value = @permit.New_Service_Underground ? "x" : ""
    form.field_by_name('Existing_Service_Underground')&.field_value = @permit.Existing_Service_Underground ? "x" : ""
    form.field_by_name('City_Town')&.field_value = city_town
    form.field_by_name('Fee')&.field_value = number_to_currency(@permit.Fee)
    form.flatten if form
  end

  tmpfile = File.join(Dir.tmpdir, "File#{@permit.id}_Receipt.pdf")
  doc.write tmpfile

  if params[:view] != "PDF"
    print_files(defaultprinter, defaultbin, tmpfile, 'portrait')
    redirect_back(fallback_location: root_path)
  else
    send_data File.binread(tmpfile), type: "application/pdf", disposition: "inline"
  end
rescue HexaPDF::Error, StandardError => e
  Rails.logger.error "Electric application PDF generation failed: #{e.message}"
  redirect_to permit_path(@permit, Permit_Type: 'Electric'),
              alert: "Failed to generate application PDF: #{e.message}"
end

# ──────────────────────────────────────────────
# Application PDF generation (Building)
# ──────────────────────────────────────────────
def building_application
  @permit_type = "Building"
  @building = Building.find(params[:id])
  authorize! :read, @building

  @architect = @building.architect
  @contractor = @building.constructionsupervisor
  @parcel = @building.parcel
  template = @building.Use_Group.in?(%w[R-3 R-4]) ? "building_app_1&2_family.pdf" : "building_commercial.pdf"
  doc = HexaPDF::Document.open(Rails.root.join("public", template).to_s)
  form = doc.acro_form
  if form
    Building.content_columns.each do |column|
      field_name = pdf_field_name(column.name)
      form.field_by_name(field_name)&.field_value = @building.send(column.name).to_s
    end
   
    form.field_by_name('Fee')&.field_value = number_to_currency(@building.Fee)
    form.field_by_name('Cost')&.field_value = number_to_currency(@building.total_cost)
    form.field_by_name('Entry_Date')&.field_value = @building.Entry_Date.to_s

    if @parcel
      Assessor.content_columns.each do |column|
        field_name = pdf_field_name(column.name)
        form.field_by_name(field_name)&.field_value = @parcel.send(column.name).to_s
      end
    end  

    if @contractor
      form.field_by_name('ContractorFirm')&.field_value = @contractor.Firm.to_s
      form.field_by_name('ContractorName')&.field_value = @contractor.Name.to_s
      form.field_by_name('ContractorLicense')&.field_value = @contractor.LicenseNumber.to_s
      form.field_by_name('ContractorPhone')&.field_value = @contractor.Phone.to_s
      form.field_by_name('ContractorAddress')&.field_value = "#{@contractor.Address} #{@contractor.City} #{@contractor.State} #{@contractor.Zip}"
    end

    if @architect
      form.field_by_name('ArchitectFirm')&.field_value = @architect.Firm.to_s
      form.field_by_name('ArchitectName')&.field_value = @architect.Name.to_s
      form.field_by_name('ArchitectLicense')&.field_value = @architect.LicenseNumber.to_s
      form.field_by_name('ArchitectPhone')&.field_value = @architect.Phone.to_s
      form.field_by_name('ArchitectAddress')&.field_value = "#{@architect.Address} #{@architect.City} #{@architect.State} #{@architect.Zip}"
    end

    appsetting = Appsetting.first
    if appsetting&.logo&.attached?
      logo_path = ActiveStorage::Blob.service.path_for(appsetting.logo.key)
      image = doc.images.add(logo_path)
      canvas = doc.pages[0].canvas(type: :overlay)
      canvas.xobject(image, at: [50, 700], width: 100, height: 50)
    end

    form.flatten if form
  end

  tmpfile = File.join(Dir.tmpdir, "File#{@building.id}_building_app.pdf")
  doc.write tmpfile

  if params[:view] != "PDF"
    print_files(defaultprinter, defaultbin, tmpfile, 'portrait')
    redirect_back(fallback_location: root_path)
  else
    send_data File.binread(tmpfile), type: "application/pdf", disposition: "inline"
  end
rescue HexaPDF::Error, StandardError => e
  Rails.logger.error "Building application PDF generation failed: #{e.message}"
  redirect_to permit_path(@building, Permit_Type: 'Building'),
              alert: "Failed to generate application PDF: #{e.message}"
end

# ──────────────────────────────────────────────
# Application PDF generation (Plumbing)
# ──────────────────────────────────────────────
def plumbing_application
  @permit_type = "Plumbing/Gas"
  @appsettings = Appsetting.find(1)
  @permit = Plumbing.find(params[:id])
  authorize! :read, @permit

  @parcel = @permit.parcel
  @contractorfirm = @permit.plumber 
  @permitfixtures = @permit.permitfixtures
  doc = HexaPDF::Document.open(Rails.root.join("public", "plumbing_permit.pdf").to_s)

  form = doc.acro_form
  if form
    if @contractorfirm
      Contractor.content_columns.each do |column|
        field_name = pdf_field_name(column.name)
        form.field_by_name(field_name)&.field_value = @contractorfirm.send(column.name).to_s
      end
    end
   
    if @parcel
      Assessor.content_columns.each do |column|
        field_name = pdf_field_name(column.name)
        form.field_by_name(field_name)&.field_value = @parcel.send(column.name).to_s
      end
    end 

    Plumbing.content_columns.each do |column|
      field_name = pdf_field_name(column.name)
      form.field_by_name(field_name)&.field_value = @permit.send(column.name).to_s
    end
      
    form.field_by_name('Building?')&.field_value = "x" if @permit.Building_Permit_Number
    form.field_by_name('CityName').field_value = @appsettings.CityName if form.field_by_name('CityName')
    form.field_by_name('Fee')&.field_value = number_to_currency(@permit.Fee)
  end

  if @permitfixtures.present?
    canvas = doc.pages[0].canvas(type: :overlay)
    y_position = 620
    canvas.font("Helvetica", size: 16)
    canvas.text("Appliances", at: [220, y_position])
    y_position -= 25

    canvas.font("Helvetica", size: 12)
    @permitfixtures.each do |fixture|
      name = fixture.plumbingfixture&.Name || fixture.Name || "Unknown"
      location = fixture.location || "N/A"
      quantity = fixture.quantity || "N/A"
      text = " #{quantity} - #{name}              #{location} "
      canvas.text(text, at: [100, y_position])
      y_position -= 15
    end
  end

  unflattened_fields = form&.flatten || []

  tmpfile = File.join(Dir.tmpdir, "File#{@permit.id}_Receipt.pdf")
  doc.write tmpfile

  if params[:view] != "PDF"
    print_files(defaultprinter, defaultbin, tmpfile, 'portrait')
    redirect_back(fallback_location: root_path)
  else
    send_data File.binread(tmpfile), type: "application/pdf", disposition: "inline"
  end
rescue HexaPDF::Error, StandardError => e
  Rails.logger.error "Plumbing application PDF generation failed: #{e.message}"
  redirect_to permit_path(@permit, Permit_Type: 'Plumbing'),
              alert: "Failed to generate application PDF: #{e.message}"
end

# ──────────────────────────────────────────────
# Application PDF generation (Gas)
# ──────────────────────────────────────────────
def gas_application
  @permit_type = "Plumbing/Gas"
  @appsettings = Appsetting.find(1)
  @permit = Plumbing.find(params[:id])
  authorize! :read, @permit

  @parcel = @permit.parcel
  @contractorfirm = @permit.plumber
  @permitfixtures = @permit.permitfixtures
  doc = HexaPDF::Document.open(Rails.root.join("public", "gas_permit.pdf").to_s)

  form = doc.acro_form
  if form
    if @contractorfirm
      Contractor.content_columns.each do |column|
        field_name = pdf_field_name(column.name)
        form.field_by_name(field_name)&.field_value = @contractorfirm.send(column.name).to_s
      end
    end
   
    if @parcel
      Assessor.content_columns.each do |column|
        field_name = pdf_field_name(column.name)
        form.field_by_name(field_name)&.field_value = @parcel.send(column.name).to_s
      end
    end 

    Plumbing.content_columns.each do |column|
      field_name = pdf_field_name(column.name)
      form.field_by_name(field_name)&.field_value = @permit.send(column.name).to_s
    end
      
    form.field_by_name('Building?')&.field_value = "x" if @permit.Building_Permit_Number
    form.field_by_name('CityName').field_value = @appsettings.CityName if form.field_by_name('CityName')
    form.field_by_name('Fee')&.field_value = number_to_currency(@permit.Fee)
  end

  if @permitfixtures.present?
    canvas = doc.pages[0].canvas(type: :overlay)
    y_position = 620
    canvas.font("Helvetica", size: 16)
    canvas.text("Appliances", at: [220, y_position])
    y_position -= 25

    canvas.font("Helvetica", size: 12)
    @permitfixtures.each do |fixture|
      name = fixture.plumbingfixture&.Name || fixture.Name || "Unknown"
      location = fixture.location || "N/A"
      quantity = fixture.quantity || "N/A"
      text = " #{quantity} - #{name}              #{location} "
      canvas.text(text, at: [100, y_position])
      y_position -= 15
    end
  end

  unflattened_fields = form&.flatten || []

  tmpfile = File.join(Dir.tmpdir, "File#{@permit.id}_Receipt.pdf")
  doc.write tmpfile

  if params[:view] != "PDF"
    print_files(defaultprinter, defaultbin, tmpfile, 'portrait')
    redirect_back(fallback_location: root_path)
  else
    send_data File.binread(tmpfile), type: "application/pdf", disposition: "inline"
  end
rescue HexaPDF::Error, StandardError => e
  Rails.logger.error "Gas application PDF generation failed: #{e.message}"
  redirect_to permit_path(@permit, Permit_Type: 'Gas'),
              alert: "Failed to generate application PDF: #{e.message}"
end

# ──────────────────────────────────────────────
# Building Permit PDF generation
# ──────────────────────────────────────────────
def building_permit
  @permit_type = "Building"
  @building = Building.find(params[:id])
  authorize! :read, @building

  @appsettings = Appsetting.find(1)
  doc = HexaPDF::Document.open(Rails.root.join("public", "Building_Permit.pdf").to_s)
  form = doc.acro_form
  if form
    Building.content_columns.each do |column|
      field_name = pdf_field_name(column.name)
      form.field_by_name(field_name)&.field_value = @building.send(column.name).to_s
    end
    form.field_by_name('CityName').field_value = @appsettings.CityName if form.field_by_name('CityName')
    
    form.field_by_name('Entry_Date')&.field_value = @building.Entry_Date
    form.field_by_name('Fee')&.field_value = number_to_currency(@building.Fee).to_s

    appsetting = Appsetting.first
    if appsetting&.logo&.attached?
      logo_path = ActiveStorage::Blob.service.path_for(appsetting.logo.key)
      image = doc.images.add(logo_path)
      canvas = doc.pages[0].canvas(type: :overlay)
      canvas.xobject(image, at: [406, 463], width: 90, height: 90)
    end

    form.flatten if form
  end

  tmpfile = File.join(Dir.tmpdir, "File#{@building.id}_Building_Permit.pdf")
  doc.write tmpfile

  if params[:view] != "PDF"
    print_files(cardprinter, cardbin, tmpfile, 'landscape')
    redirect_back(fallback_location: root_path)
  else
    send_data File.binread(tmpfile), type: "application/pdf", disposition: "inline"
  end
rescue HexaPDF::Error, StandardError => e
  Rails.logger.error "Building permit PDF generation failed: #{e.message}"
  redirect_to permit_path(@building, Permit_Type: 'Building'),
              alert: "Failed to generate permit PDF: #{e.message}"
end

  # ──────────────────────────────────────────────
  # Print files helper (for card printing, etc.)
  # ──────────────────────────────────────────────
  def print_files(printer, bin, file, orientation)
    # Basic safety checks
    return unless File.exist?(file) && File.size(file) < 10.megabytes

    pdf_data = File.binread(file)
    base64_pdf = Base64.strict_encode64(pdf_data)

    render inline: <<~HTML
      <embed src="data:application/pdf;base64,#{base64_pdf}" type="application/pdf" width="100%" height="100%" />
      <script>window.print();</script>
    HTML
  end

  # ──────────────────────────────────────────────
  # Export helper (CSV generation)
  # ──────────────────────────────────────────────
  def convert_to_csv(rows, col_names, type)
    require 'csv'

    col_names = col_names.split(",").map(&:strip) if col_names.is_a?(String)

    CSV.generate do |csv|
      csv << ['', '', '', type] # Visibility gap
      csv << col_names # Header

      rows.each do |row|
        csv << col_names.map do |name|
          method_name = name.strip.underscore
          if row.respond_to?(method_name)
            row.send(method_name)
          else
            row.send(name) rescue nil
          end
        end
      end
    end
  end

  def contractor_update
    license_number = nil
    license_class = nil
    
    if params[:building].present? && params[:building][:Contractor_License].present?
      license_number = params[:building][:Contractor_License]
      license_class = params.dig(:building, :License_Class).presence
    elsif params[:electric].present? && params[:electric][:License_Number].present?
      license_number = params[:electric][:License_Number]
      license_class = params[:electric][:License_Class]
    elsif params[:id].present?
      @permit = Permit.find_by(id: params[:id])
      if @permit.is_a?(Building)
        license_number = @permit.Contractor_License
        license_class = "CS"
      elsif @permit.is_a?(Electric)
        license_number = @permit.License_Number
        license_class = @permit.License_Class
      end
    end
    
    render_contractor_license_partial("contractors/license1", license_number, license_class)
  end

  def contractor_update2
    license_number = nil
    license_class = nil
    
    if params[:electric].present?
      license_number = params[:electric][:License_Number_Two]
      license_class = params[:electric][:License_Class_Two]
    elsif params[:id].present?
      @permit = Electric.find_by(id: params[:id])
      if @permit
        license_number = @permit.License_Number_Two
        license_class = @permit.License_Class_Two
      end
    end
    
    render_contractor_license_partial("contractors/license2", license_number, license_class)
  end

  def contractor_update3
    license_number = nil
    license_class = nil
    
    if params[:plumbing].present?
      license_number = params[:plumbing][:Plumber_License_Number]
      license_class = params[:plumbing][:Plumber_License_Type]
    elsif params[:id].present?
      @permit = Plumbing.find_by(id: params[:id])
      if @permit
        license_number = @permit.Plumber_License_Number
        license_class = @permit.Plumber_License_Type
      end
    end
    
    render_contractor_license_partial("contractors/license1", license_number, license_class)
  end

  def hic_update
    render_contractor_license_partial("contractors/license1", params.dig(:building, :HIC), "HIC")
  end

  def architect_update
    render_contractor_license_partial("contractors/license1", params.dig(:building, :Architect_License), "AR")
  end

  def general_update
    render_contractor_license_partial("contractors/license1", params.dig(:building, :General_Contractor), "CS")
  end

  def engineer_one_update
    render_building_engineer_update(:Engineer_One)
  end

  def engineer_two_update
    render_building_engineer_update(:Engineer_Two)
  end

  def engineer_three_update
    render_building_engineer_update(:Engineer_Three)
  end

  def engineer_four_update
    render_building_engineer_update(:Engineer_Four)
  end

  def engineer_five_update
    render_building_engineer_update(:Engineer_Five)
  end

  def engineer_six_update
    render_building_engineer_update(:Engineer_Six)
  end

  # ──────────────────────────────────────────────
  # Private methods
  # ──────────────────────────────────────────────
  private

  def render_building_engineer_update(field)
    render_contractor_license_partial("contractors/license1", params.dig(:building, field), "PE")
  end

  def render_contractor_license_partial(partial, license_number, license_class)
    licensee = Contractor.find_for_permit_lookup(license_number, license_class)
    if licensee
      render partial: partial, locals: { licensee: licensee }
    else
      head :ok
    end
  end

  def setup_form_variables
    @setting = Appsetting.first
    Licenseclass.seed_catalog! if Licenseclass.column_names.include?("code") && !Licenseclass.exists?(code: "A1", slot: "business")
    @licenseclasses = Licenseclass.order(:state, :trade, :code).to_a
    @usegroups = Usegroup.all.order('usegroup')
    @constructiontypes = Constructiontype.all.order('Name')
    @permittypes = Permittype.all.order('Name')
    @plumbing_fixtures = Plumbingfixture.all.order(:Name)
    @disable = false
  end

  def load_permit_licensees
    case @permit_type
    when "Electric"
      if @permit.respond_to?(:puller_locked?) && @permit.puller_locked? && @permit.parsed_puller_snapshot["contractor"].present?
        @contractor = @permit.snapshot_licensee("contractor")
        @contractor2 = @permit.snapshot_licensee("licensee")
      else
        @contractor = Contractor.find_for_permit_lookup(@permit.License_Number, @permit.License_Class) if @permit.License_Number.present?
        @contractor2 = Contractor.find_for_permit_lookup(@permit.License_Number_Two, @permit.License_Class_Two) if @permit.License_Number_Two.present?
      end
    when "Building"
      if @permit.respond_to?(:puller_locked?) && @permit.puller_locked? && @permit.parsed_puller_snapshot["contractor"].present?
        @contractor = @permit.snapshot_licensee("contractor")
        @architect = @permit.snapshot_licensee("architect")
      else
        if @permit.Contractor_License.present?
          @permit.License_Class = "CS" if @permit.License_Class.blank?
          @contractor = Contractor.find_for_permit_lookup(@permit.Contractor_License, @permit.License_Class)
        end
        @architect = Contractor.find_for_permit_lookup(@permit.Architect_License, "AR") if @permit.Architect_License.present?
      end
      @hic = Contractor.find_for_permit_lookup(@permit.HIC, "HIC") if @permit.HIC.present?
      @general = Contractor.find_for_permit_lookup(@permit.General_Contractor, "CS") if @permit.General_Contractor.present?
      %w[One Two Three Four Five Six].each do |slot|
        number = @permit.public_send("Engineer_#{slot}")
        next if number.blank?

        instance_variable_set("@engineer_#{slot.downcase}", Contractor.find_for_permit_lookup(number, "PE"))
      end
    when "Plumbing", "Gas", "Plumbing/Gas"
      if @permit.respond_to?(:puller_locked?) && @permit.puller_locked? && @permit.parsed_puller_snapshot["contractor"].present?
        @contractor = @permit.snapshot_licensee("contractor")
      else
        @contractor = Contractor.find_for_permit_lookup(@permit.Plumber_License_Number, @permit.Plumber_License_Type) if @permit.Plumber_License_Number.present?
      end
    end
  end

  def find_permit_by_type(id, permit_type)
    case permit_type
    when "Electric"
      Electric.includes(:status_histories).find(id)
    when "Building"
      Building.includes(:status_histories).find(id)
    when "Plumbing", "Gas", "Plumbing/Gas"
      Plumbing.includes(:status_histories, :permitfixtures).find(id)
    else
      raise "Invalid permit type: #{params[:Permit_Type]}"
    end
  end

  def puller_identity_fields(kind)
    case kind
    when :electric
      %i[Owner Owner_Phone License_Class License_Number License_Class_Two License_Number_Two Business_License_Class Business_License_Number]
    when :plumbing
      %i[Owner Owner_Phone Plumber_License_Type Plumber_License_Number Plumber_Name Plumber_Name_Two PlumberAddress PlumberCity PlumberState PlumberZipcode PlumberTelNo]
    when :building
      %i[Owner Owner_Phone Owner_Street Owner_Street_Number Owner_City Owner_State Owner_Zip Contractor_License Architect_License HIC General_Contractor Engineer_One Engineer_Two Engineer_Three Engineer_Four Engineer_Five Engineer_Six]
    else
      []
    end
  end

  def staff_permit_editor?
    return false unless user_signed_in?

    current_user.admin? || current_user.has_role?("Manager") || current_user.has_role?("Clerk") || current_user.inspector?
  end

  def electric_params
    base = [
      :Entry_Date, :Parcel, :Street_Number, :Street_Name, :Unit, :Owner,
      :Owner_Phone, :Work_Type, :Plans_Submitted, :Permit_Type,
      :Description, :Liability_Yes, :Liability_No, :Owner_Agent_Signature,
      :Owner_Agent, :signature, :Building_Permit_Number, :Building_Cost,
      :New_Service_Overhead, :Existing_Service_Overhead,
      :New_Service_Underground, :Existing_Service_Underground,
      :Existing_Service_Amps, :Existing_Service_Volts, :Existing_Service_Meters,
      :New_Service_Amps, :New_Service_Volts, :New_Service_Meters,
      :Feeder_Ampacity, :Util_Authorization_Number, :Temporary_Service, :Notes,
      :Recessed_Luminaires, :Paddle_Fans, :Transformers, :Transformers_KVA,
      :Luminaire_Outlet, :Hot_Tubs, :Generators, :Generators_KVA, :Luminaires,
      :EBUs, :Receptacles, :Oil_Burners, :Fire_Alarm_Zones, :Switches,
      :Gas_Burners, :Fire_Alarm_Initiating_Devices, :Ranges, :AC, :AC_Tons,
      :Fire_Alarm_Alerting_Devices, :Disposals, :Heat_Pump, :Heat_Pump_Tons,
      :Heat_Pump_KW, :Fire_Alarm_Self_Contained_Devices, :Dishwashers,
      :Space_Heating_KW, :Dryers, :Heating_Appliances, :Heating_Appliances_KW,
      :Security_System_Devices, :Water_Heaters, :Signs, :Data_Wiring_Devices,
      :Hydromassage_Bathtubs, :Motors, :Motors_HP, :Telecomm_Devices,
      :Estimated_Value, :Work_to_Start, :Insurance_Type, :Specify_Insurance,
      :License_Class, :License_Number, :License_Class_Two, :License_Number_Two,
      :Business_License_Class, :Business_License_Number,
      :Security_License, :Owner_Agent_Phone
    ]
    staff = [:Permit, :Approval, :Fee, :updated_by, :created_by]
    base -= puller_identity_fields(:electric) if @permit.respond_to?(:puller_locked?) && @permit.puller_locked?
    params.require(:electric).permit(*(staff_permit_editor? ? base + staff : base))
  end

  def plumbing_params
    base = [
      :Entry_Date, :Parcel, :Street_Number, :Street_Name, :Unit, :Owner,
      :Occupancy_Type, :Owner_Phone, :Work_Type, :Plans_Submitted,
      :Permit_Type, :Description, :RINote, :FINote,
      :Plumber_License_Type, :Plumber_License_Number, :Liability_Yes,
      :Liability_No, :Owner_Agent_Signature, :Owner_Agent, :signature,
      :Building_Permit_Number, :Building_Cost, :job_cost,
      :docs_file_description, :docs_content_type, :docs_file_size, :docs_updated_at,
      :Plumber_Name, :Plumber_Name_Two, :PlumberAddress, :PlumberCity,
      :PlumberState, :PlumberZipcode, :PlumberTelNo
    ]
    staff = [:Permit, :Approval, :Fee, :Payment_Date, :Final_Co, :Temp_Co, :Check_Number, :updated_by, :created_by, :updated_at]
    base -= puller_identity_fields(:plumbing) if @permit.respond_to?(:puller_locked?) && @permit.puller_locked?
    params.require(:plumbing).permit(*(staff_permit_editor? ? base + staff : base),
      permitfixtures_attributes: [:id, :_destroy, :Name, :location, :quantity, :plumbing_id, :plumbing_fixture_id])
  end

  def building_params
    base = [
      :Entry_Date, :Parcel, :Street_Number, :Street_Name, :Unit, :Owner,
      :Owner_Phone, :Description, :Cost, :Zoning, :Use_Group,
      :Electric_Fee, :Plumbing_Fee, :Gas_Fee, :Fire_Fee, :Architect_License,
      :Contractor_License, :HIC, :General_Contractor, :Engineer_One,
      :Engineer_Two, :Engineer_Three, :Engineer_Four, :Engineer_Five,
      :Engineer_Six, :Proposed_Total_Height, :Proposed_Stories,
      :Proposed_Floor_Area, :Proposed_Total_Area, :Permit_Type, :planlocation,
      :docs_file_name, :docs_file_description, :docs_content_type,
      :docs_file_size, :docs_updated_at, :Accepted_Street, :Lot_Area,
      :Frontage, :Front_Yard_Setback_Required, :Front_Yard_Setback_Provided,
      :Side_Yard_Setback_Required, :Side_Yard_Setback_Provided,
      :Rear_Yard_Setback_Required, :Rear_Yard_Setback_Provided,
      :Water_Supply, :Flood_Zone, :Outside_Flood_Zone,
      :Sewage_Disposal_System, :Owner_Street, :Owner_Street_Number,
      :Owner_City, :Owner_State, :Owner_Zip, :Agent, :Agent_Street,
      :Agent_Street_Number, :Agent_City, :Agent_State, :Agent_Zip,
      :Agent_Phone, :Building_Cost, :Electrical_Cost, :Plumbing_Cost,
      :Mechanical_Hvac_Cost, :Mechanical_Fire_Cost,
      :Signed_Workers_Comp, :Owner_Authorization, :Owner_Authorized_Agent,
      :Owner_Agent_Declaration, :General_Contractor_Applicable,
      :General_Contractor_Not_Applicable, :Architect_Not_Applicable,
      :Engineer_One_Resposibility, :Engineer_Two_Resposibility,
      :Engineer_Three_Resposibility, :Engineer_Four_Resposibility,
      :Engineer_Five_Resposibility, :Engineer_Six_Resposibility,
      :Existing_Use_Group, :Existing_Hazard_Index, :Proposed_Use_Group,
      :Proposed_Hazard_Index, :Existing_Stories, :Existing_Floor_Area,
      :Existing_Total_Area, :Existing_Total_Height,
      :Structural_Peer_Review, :Liability, :Insurance_Type, :Specify_Insurance,
      :Owner_Agent_Signature, :Owner_Agent, :signature
    ]
    staff = [:Permit, :Fee, :Approval, :Final_Co, :Temp_Co, :Payment_Date, :Check_Number, :updated_at, :updated_by, :created_by, :created_at]
    base -= puller_identity_fields(:building) if @permit.respond_to?(:puller_locked?) && @permit.puller_locked?
    params.require(:building).permit(*(staff_permit_editor? ? base + staff : base),
      buildinggroups_attributes: [:id, :_destroy, :location, :usegroup_id, :load])
  end

  def increment_app_counter
    @permitnumber = Permitnumber.first
    @permitnumber&.increment!(:appnumber)
  end

  def apply_plumbing_or_gas_type(scope, permit_type)
    case permit_type
    when "Gas"
      scope.where(Permit_Type: "Gas")
    when "Plumbing"
      scope.where("Permit_Type IS NULL OR Permit_Type = '' OR Permit_Type IN (?)", ["Plumbing", "Plumbing/Gas"])
    else
      scope
    end
  end

  def dashboard_index_filter?
    params[:open].to_s == "1" || params[:status].present?
  end

  def contractor_owned_index_scope(scope, permit_type)
    contractor = current_contractor
    ids = case permit_type
          when "Building"
            contractor.contractor_permits.pluck(:id)
          when "Plumbing", "Gas", "Plumbing/Gas"
            contractor.plumber_permits.pluck(:id)
          else
            (contractor.firm_permits.pluck(:id) + contractor.licensee_permits.pluck(:id)).uniq
          end
    ids.empty? ? scope.none : scope.where(id: ids)
  end

  def apply_signed_in_contractor_to_new_permit
    contractor = current_contractor
    return unless contractor_signed_in? && contractor

    klass = Licenseclass.normalize(contractor.LicenseClass)
    number = contractor.LicenseNumber.to_s.strip
    return if klass.blank? || number.blank?

    found = Contractor.find_for_permit_lookup(number, klass)
    return unless found

    case @permit_type
    when "Electric"
      return unless contractor.pulls_electric?
      @permit.License_Class = klass
      @permit.License_Number = number
      if contractor.respond_to?(:BusinessLicenseNumber) && contractor.BusinessLicenseNumber.present?
        @permit.Business_License_Class = contractor.BusinessLicenseClass
        @permit.Business_License_Number = contractor.BusinessLicenseNumber
      end
    when "Plumbing", "Gas", "Plumbing/Gas"
      return unless contractor.pulls_plumbing?
      @permit.Plumber_License_Type = klass
      @permit.Plumber_License_Number = number
    when "Building"
      return unless contractor.pulls_building?
      @permit.License_Class = klass if @permit.respond_to?(:License_Class=)
      @permit.Contractor_License = number
    else
      return
    end

    @contractor = found
  end

  def contractor_license_for_trades?(klass, *trades)
    keys = Licenseclass.keys_for_trades(*trades).map { |key| key.to_s.upcase }
    return keys.include?(klass.to_s.upcase) if keys.any?

    fallback = {
      "Electric" => %w[A AA E EE JR MR C D B],
      "Plumbing" => %w[MP JP],
      "Gas" => %w[MG JG],
      "Building" => %w[CS HIC AR PE]
    }
    trades.flatten.any? { |trade| Array(fallback[trade]).include?(klass.to_s.upcase) }
  end

  def permit_started_from_parcel_or_building?
    from_parcel = params[:parcel].present?
    from_building = params[:BldPermit].present? || params[:building_permit_id].present?
    permit_type = params[:Permit_Type].presence || "Electric"

    if permit_type == "Building"
      from_parcel
    else
      from_parcel || from_building
    end
  end

  def permit_start_required_message
    if (params[:Permit_Type].presence || "Electric") == "Building"
      "Start a building permit from a parcel."
    else
      "Electric, plumbing, and gas permits start from a parcel or a building permit."
    end
  end

  def check_contractor_permit_access
    return if user_signed_in? || contractor_signed_in?
    redirect_to new_contractor_session_path, alert: "Please log in to access permits."
  end

  # Dispatchers (placeholders - implement as needed)
  def sendtoscreen
    # Your implementation for screen display
  end

  def receipt
    @permit_type = params[:Permit_Type]
    @permit = find_permit_by_type(params[:id], @permit_type)
    authorize! :read, @permit

    case @permit_type
    when "Electric"   then electric_receipt
    when "Building"   then building_receipt
    when "Plumbing", "Gas", "Plumbing/Gas" then plumbing_receipt
    else
      redirect_to permit_path(@permit, Permit_Type: @permit_type),
                  alert: "Receipt not available for this permit type."
    end
  end

  def application
    @permit_type = params[:Permit_Type]
    @permit = find_permit_by_type(params[:id], @permit_type)
    authorize! :read, @permit

    case @permit_type
    when "Electric"   then electric_application
    when "Building"   then building_application
    when "Plumbing"   then plumbing_application
    when "Gas"        then gas_application
    when "Plumbing/Gas"
      @permit.Permit_Type == "Gas" ? gas_application : plumbing_application
    else
      redirect_to permit_path(@permit, Permit_Type: @permit_type),
                  alert: "Application form not available for this permit type."
    end
  end
end