class ContractorDashboardController < ApplicationController
  PREVIEW = ContractorPermitQuery::PREVIEW

  def index
    return unless require_contractor!

    query = ContractorPermitQuery.new(@contractor)
    @draft_total = query.count("draft")
    @submitted_total = query.count("submitted")
    @under_review_total = query.count("under_review")
    @waiting_payment_total = query.count("payment")
    @open_permits_total = query.count("open")

    @recent_draft_permits = query.preview("draft")
    @recent_submitted_permits = query.preview("submitted")
    @recent_under_review_permits = query.preview("under_review")
    @recent_waiting_payment_permits = query.preview("payment")
    @recent_open_permits = query.preview("open")

    @draft_by_type = query.counts_by_type("draft")
    @submitted_by_type = query.counts_by_type("submitted")
    @under_review_by_type = query.counts_by_type("under_review")
    @payment_by_type = query.counts_by_type("payment")
    @open_by_type = query.counts_by_type("open")

    inspections = DashboardInspectionQuery.for_contractor(@contractor)
    @scheduled_inspections_total = inspections.size
    @scheduled_inspections = inspections.first(DashboardInspectionQuery::PREVIEW)
  end

  def permits
    return unless require_contractor!

    filter = ContractorPermitQuery::FILTERS.include?(params[:filter].to_s) ? params[:filter].to_s : "open"
    redirect_to helpers.dashboard_status_index_path(filter)
  end

  private

  def require_contractor!
    @contractor = current_contractor
    return true if @contractor

    redirect_to new_contractor_session_path, alert: "Please log in to access your dashboard."
    false
  end
end
