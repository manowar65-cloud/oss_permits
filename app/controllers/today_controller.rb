# app/controllers/today_controller.rb
class TodayController < ApplicationController
  include Pagy::Backend
  # Authentication is handled by ApplicationController

  def today
    @today = parse_date(params[:search]) || parse_date(params[:month]) || Date.new(2025, 9, 9)
    today_date = Date.new(2025, 9, 9)
    search = params[:search] || today_date.strftime("%Y-%m-%d")
    sort = "appt_start"

    # Handle both user and contractor authentication
    if contractor_signed_in?
      # Check if contractor should have user-like access (same email as existing user)
      associated_user = User.find_by(email: current_contractor&.Email)

      if associated_user.present?
        # Contractor has same email as user - give them full inspection access
        logger.debug "Contractor #{current_contractor.Email} has associated user - using full inspection access"
        inspector = associated_user.name
        query = Inspection.search(inspector, "1", search, params[:page], safe_sort_column(sort))
        @pagy_inspections, @inspections = pagy(query, items: 15)
       else
         # Regular contractor - load contractor permits
         logger.debug "Regular contractor - loading contractor permits"
         load_contractor_permits

         @pagy_inspections, @inspections = pagy(Inspection.none, items: 6)
       end
    elsif user_signed_in?
      # Regular user logic
      inspector = current_user.name
      query = Inspection.search(inspector, "1", search, params[:page], safe_sort_column(sort))
      @pagy_inspections, @inspections = pagy(query, items: 15)
    else
      # No one logged in
      @pagy_inspections, @inspections = pagy(Inspection.none, items: 15)
    end

    respond_to do |format|
      format.html { render :today }
      format.xml { render xml: @inspections }
    end
  end

  def index
    # Role-based routing to appropriate dashboard
    if user_signed_in?
      if current_user.admin? || current_user.has_role?('Manager')
        redirect_to dashboard_index_path and return
      end
    end
    
    # Force redirect if no one is authenticated
    unless user_signed_in? || contractor_signed_in?
      logger.debug "TodayController#index: No authentication found, redirecting to login"
      redirect_to login_path, alert: "Please log in to access this page."
      return
    end

    @today = parse_date(params[:month]) || Date.new(2025, 9, 9)
    @permit_type = " Today is #{@today.strftime("%Y-%m-%d")}"

    # Initialize variables to prevent view errors
    @permit_status_groups = {}
    @total_permits = 0

    # Handle both user and contractor authentication
    logger.debug "TodayController#index: current_contractor = #{current_contractor&.id}, current_user = #{current_user&.id}"
    logger.debug "TodayController#index: contractor_signed_in? = #{contractor_signed_in?}, user_signed_in? = #{user_signed_in?}"

    if contractor_signed_in?
      # Contractor is logged in - use main dashboard with contractor logic
      logger.debug "TodayController: Contractor detected - #{current_contractor&.Email}"
      logger.debug "TodayController: Using main dashboard with contractor logic"

      # Load contractor-specific data for the main dashboard
      load_contractor_permits

      # For contractors, don't load tickets, documents, or inspections
      @pagy_tickets, @tickets = pagy(Ticket.none, items: 15)
      @pagy_documents, @documents = pagy(Document.none, items: 15)
      @pagy_cofos, @cofos = pagy(Cofo.none, items: 15)
      @pagy_inspections, @inspections = pagy(Inspection.none, items: 6)
    elsif user_signed_in?
      # Regular user is logged in
      logger.debug "User logged in - using user-specific logic"
      inspector = current_user.name
      load_permits_by_status
      @inspections = Inspection.none

      calculate_status_counts
      load_dashboard_inspections
      load_fee_revenue
    else
      # No one is logged in - initialize empty data
      logger.debug "No user or contractor logged in"
      @pagy_tickets, @tickets = pagy(Ticket.none, items: 15)
      @pagy_documents, @documents = pagy(Document.none, items: 15)
      @pagy_cofos, @cofos = pagy(Cofo.none, items: 15)
      @pagy_inspections, @inspections = pagy(Inspection.none, items: 6)

      # Initialize status counts
      @submitted_permits = []
      @submitted_permits_count = 0
      @under_review_permits = []
      @under_review_count = 0
      @approved_payment_permits = []
      @approved_payment_count = 0
      @overdue_documents = []
      @overdue_documents_count = 0
    end

    respond_to do |format|
      format.html
      format.xml { render xml: @inspections }
    end
  end

  private

  def load_fee_revenue
    @fee_revenue = FeeRevenue.snapshot(grain: params[:fees], as_of: params[:fees_on], compare_to: params[:fees_vs])
  end

  def parse_date(date_string)
    return unless date_string
    Date.parse(date_string)
  rescue ArgumentError
    nil
  end

  def load_contractor_permits
    @contractor = current_contractor

    if @contractor.nil?
      @draft_electric_permits = []
      @draft_plumbing_permits = []
      @draft_building_permits = []
      @electric_permits = []
      @plumbing_permits = []
      @building_permits = []
      @issued_electric = []
      @issued_plumbing = []
      @issued_building = []
      @contractor_draft_permits = []
      @contractor_submitted_permits = []
      @contractor_under_review_permits = []
      @contractor_waiting_payment_permits = []
      @contractor_open_permits = []
      @draft_total = 0
      @submitted_total = 0
      @under_review_total = 0
      @waiting_payment_total = 0
      @open_permits_total = 0
      @recent_draft_permits = []
      @recent_submitted_permits = []
      @recent_under_review_permits = []
      @recent_waiting_payment_permits = []
      @recent_open_permits = []
      return
    end

    query = ContractorPermitQuery.new(@contractor)
    @contractor_draft_permits = query.for("draft")
    @contractor_submitted_permits = query.for("submitted")
    @contractor_under_review_permits = query.for("under_review")
    @contractor_waiting_payment_permits = query.for("payment")
    @contractor_open_permits = query.for("open")

    @draft_total = @contractor_draft_permits.size
    @submitted_total = @contractor_submitted_permits.size
    @under_review_total = @contractor_under_review_permits.size
    @waiting_payment_total = @contractor_waiting_payment_permits.size
    @open_permits_total = @contractor_open_permits.size

    @recent_draft_permits = @contractor_draft_permits.first(5)
    @recent_submitted_permits = @contractor_submitted_permits.first(5)
    @recent_under_review_permits = @contractor_under_review_permits.first(5)
    @recent_waiting_payment_permits = @contractor_waiting_payment_permits.first(5)
    @recent_open_permits = @contractor_open_permits.first(5)
    @draft_by_type = query.counts_by_type("draft")
    @submitted_by_type = query.counts_by_type("submitted")
    @under_review_by_type = query.counts_by_type("under_review")
    @payment_by_type = query.counts_by_type("payment")
    @open_by_type = query.counts_by_type("open")
  end

  def handle_contractor_permits
    # Ensure we have a valid contractor
    return unless current_contractor

    permit_scope = case current_contractor.LicenseType
                    when "Electric" then current_contractor.firm_permits
                    when "Plumbing" then current_contractor.plumber_permits
                    when "Building" then current_contractor.contractor_permits
                    else return
   end

    # Filter permits by status for contractor dashboard
    # Draft applications (APP permits)
    @contractor_draft_permits = permit_scope.where(status: 0).where("Permit LIKE ?", "APP%") # Draft

    # Submitted applications (APP permits that have been submitted for review)
    @contractor_submitted_permits = permit_scope.where(status: 1).where("Permit LIKE ?", "APP%") # Submitted

    # Under Review applications (APP permits under review)
    @contractor_under_review_permits = permit_scope.where(status: 2).where("Permit LIKE ?", "APP%") # Under Review

    # Approved applications waiting for payment (status 4 = approved, 8 = payment_required)
    @contractor_approved_permits = permit_scope.where(status: 4).where("Permit LIKE ?", "APP%") # Waiting for Payment

    # Approved applications waiting for payment (status 4 = approved, 8 = payment_required)
    @contractor_waiting_payment_permits = permit_scope.where(status: 8).where("Permit LIKE ?", "APP%") # Waiting for Payment

    @contractor_open_permits = permit_scope.where.not("Permit LIKE ?", "APP%").where.not(status: ContractorPermitQuery::CLOSED_STATUSES)

    # Legacy variables for backward compatibility
    @unapproved_apps = @contractor_draft_permits
    @open_permits = permit_scope.where(status: [0, 1, 3, 8]).where("Permit LIKE ?", "APP%")
  end

  def safe_sort_column(column)
    allowed_columns = %w[ApptStart due_date date_expires]
    allowed_columns.include?(column) ? column : "ApptStart"
  end

  def sort_direction
    %w[asc desc].include?(params[:direction]) ? params[:direction] : "asc"
  end

  def load_permits_by_status
    # Load permits based on user roles and permissions
    if current_user
      if current_user.admin? || current_user.has_role?('admin')
        # Admin users see all permits from all specialty tables
        @electric_permits = Electric.where("Permit LIKE ?", "APP%").limit(10)
        @building_permits = Building.where("Permit LIKE ?", "APP%").limit(10)
        @plumbing_permits = Plumbing.where("Permit LIKE ?", "APP%").limit(10)
      elsif current_user.inspector? || current_user.has_role?("Inspector") || current_user.has_role?("inspector")
        current_user.inspector_permit_models.each do |model|
          records = model.where("Permit LIKE ?", "APP%").limit(10)
          case model.name
          when "Electric" then @electric_permits = records
          when "Building" then @building_permits = records
          when "Plumbing" then @plumbing_permits = records
          end
        end
      end
    end

    # Initialize variables to prevent view errors
    @permit_status_groups = {}
    @total_permits = (@electric_permits&.count || 0) + (@building_permits&.count || 0) + (@plumbing_permits&.count || 0)
  end

  def calculate_status_counts
    # Calculate counts and load data for dashboard status boxes
    logger.debug "calculate_status_counts: current_user = #{current_user&.id}, name = #{current_user&.name}"
    logger.debug "calculate_status_counts: roles = #{current_user&.roles.inspect if current_user}"
    logger.debug "calculate_status_counts: admin? = #{current_user&.admin? rescue 'error'}, has_role?('admin') = #{current_user&.has_role?('admin') rescue 'error'}"
    logger.debug "calculate_status_counts: has_role?('Electric') = #{current_user&.has_role?('Electric') rescue 'error'}"
    logger.debug "calculate_status_counts: has_role?('Inspector') = #{current_user&.has_role?('Inspector') rescue 'error'}"
    logger.debug "calculate_status_counts: has_role?('inspector') = #{current_user&.has_role?('inspector') rescue 'error'}"
    logger.debug "calculate_status_counts: has_role?('Building') = #{current_user&.has_role?('Building') rescue 'error'}"
    logger.debug "calculate_status_counts: has_role?('Plumbing/Gas') = #{current_user&.has_role?('Plumbing/Gas') rescue 'error'}"

    if current_user && (current_user.admin? || current_user.has_role?('admin'))
      # Admin sees all permits - load both counts and actual records
      @submitted_permits, @submitted_permits_count = preview_scopes(status_scopes([Electric, Building, Plumbing], 1))
      @submitted_total = @submitted_permits_count

      @under_review_permits, @under_review_count = preview_scopes(status_scopes([Electric, Building, Plumbing], 2))
      @under_review_total = @under_review_count

      @approved_payment_permits, @approved_payment_count = preview_scopes(status_scopes([Electric, Building, Plumbing], 4))

      @payment_required_permits, @payment_required_count = preview_scopes(status_scopes([Electric, Building, Plumbing], 8))
      @waiting_payment_total = @payment_required_count

      @contractor_open_permits, @open_permits_total = preview_scopes(open_permit_scopes([Electric, Building, Plumbing]))


      load_overdue_documents
      load_expired_cos
      load_expired_cis
    elsif current_user && (current_user.inspector? || current_user.has_role?("Inspector") || current_user.has_role?("inspector"))
      logger.debug "Inspector detected: #{current_user.name}, roles: #{current_user.roles.inspect}"
      inspector_name = current_user.name
      models = current_user.inspector_permit_models
      models = [Electric, Building, Plumbing] if models.empty?

      @contractor_draft_permits, @draft_permits_count = preview_scopes(status_scopes(models, 0))
      @draft_total = @draft_permits_count
      @draft_count = @draft_permits_count
      @draft_permits = @contractor_draft_permits

      @submitted_permits, @submitted_permits_count = preview_scopes(status_scopes(models, 1))
      @submitted_total = @submitted_permits_count

      @under_review_permits, @under_review_count = preview_scopes(status_scopes(models, 2))
      @under_review_total = @under_review_count

      @approved_payment_permits, @approved_payment_count = preview_scopes(status_scopes(models, 4))

      @payment_required_permits, @payment_required_count = preview_scopes(status_scopes(models, 8))
      @waiting_payment_total = @payment_required_count

      @contractor_open_permits, @open_permits_total = preview_scopes(open_permit_scopes(models))
      @open_permits = @contractor_open_permits

      load_overdue_documents(inspector_name)
      load_expired_cos
      load_expired_cis
    else
      # Default values
      logger.debug "Falling back to default values for user: #{current_user&.name if current_user}"
      @contractor_draft_permits = []
      @draft_permits_count = 0
      @submitted_permits = []
      @submitted_permits_count = 0
      @under_review_permits = []
      @under_review_count = 0
      @approved_payment_permits = []
      @approved_payment_count = 0
      @overdue_documents = []
      @overdue_documents_count = 0
      @expired_cos = []
      @expired_cos_count = 0
      @expired_cis = []
      @expired_cis_count = 0
      @contractor_open_permits = []
      @open_permits_total = 0
    end
  end

  def load_overdue_documents(inspector_name = nil)
    scope = Document.where("Entry_Date < ? AND (Final IS NULL OR Final = 0)", Date.current)
    scope = scope.where(Inspector: inspector_name) if inspector_name.present?
    @overdue_documents, @overdue_documents_count = preview_ordered(scope, :Entry_Date)
  end

  def load_expired_cos
    scope = Cofo.where("Date_Expires < ? AND (Final IS NULL OR Final = 0)", Date.current)
    @expired_cos, @expired_cos_count = preview_ordered(scope, :Date_Expires)
  end

  def load_expired_cis
    @expired_cis, @expired_cis_count = preview_ordered(Certinspection.expired, :Date_Issued)
  end

  def load_dashboard_inspections
    list = DashboardInspectionQuery.for_staff(current_user)
    @scheduled_inspections_total = list.size
    @scheduled_inspections = list.first(DashboardInspectionQuery::PREVIEW)
  end

  def status_scopes(models, status)
    models.map { |model| model.where("status = ? AND Permit LIKE ?", status, "APP%").order(updated_at: :desc) }
  end

  def open_permit_scopes(models)
    models.map { |model|
      model.where.not("Permit LIKE ?", "APP%").where.not(status: ContractorPermitQuery::CLOSED_STATUSES).order(updated_at: :desc)
    }
  end

  def preview_ordered(scope, column, preview = ContractorPermitQuery::PREVIEW)
    [scope.order(column => :asc).limit(preview).to_a, scope.count]
  end

  def preview_scopes(scopes, preview = ContractorPermitQuery::PREVIEW)
    scopes = Array(scopes).compact
    count = scopes.sum { |scope| scope.except(:order, :limit, :offset).count }
    rows = scopes.flat_map { |scope| scope.limit(preview).to_a }
    list = rows.sort_by { |permit| permit.updated_at || permit.created_at || Time.at(0) }.reverse.first(preview)
    [list, count]
  end

  def preview_with_count(records, preview = ContractorPermitQuery::PREVIEW)
    list = Array(records).sort_by { |permit| permit.updated_at || permit.created_at || Time.at(0) }.reverse
    [list.first(preview), list.size]
  end
end