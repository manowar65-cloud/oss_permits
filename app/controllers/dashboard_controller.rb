class DashboardController < ApplicationController
  before_action :authenticate_user!

  def index
    @users = User.where('id != ?', current_user.id.to_s).all

    load_workflow_stats
    load_recent_activity
    load_user_tasks
    load_overdue_items
    load_analytics if current_user.admin? || current_user.has_role?('Manager')
    load_all_pipeline if current_user.has_role?('Clerk')

    if current_user.inspector?
      load_inspector_pipeline
    end
    load_scheduled_inspections
    load_fee_revenue
  end

  private

  def load_workflow_stats
    @total_permits = Building.count + Electric.count + Plumbing.count
    @permits_by_type = { building: Building.count, electric: Electric.count, plumbing: Plumbing.count }
  end

  def load_recent_activity
    @recent_activity = StatusHistory.includes(:trackable).where('created_at >= ?', 7.days.ago).order(created_at: :desc).limit(10)
  end

  def load_user_tasks
    @my_tasks = case
    when current_user.admin? || current_user.has_role?('Manager')
      (Building.where(status: [1,2,3]).to_a + Electric.where(status: [1,2,3]).to_a + Plumbing.where(status: [1,2,3]).to_a).sort_by { |p| p.updated_at || 1.year.ago }.reverse[0,10]
    when current_user.inspector?
      models = current_user.inspector_permit_models
      if models.empty?
        Electric.none
      else
        models.flat_map { |model| model.where(status: [1, 2, 3, 4]).order(updated_at: :desc).limit(10).to_a }
          .sort_by { |permit| permit.updated_at || 1.year.ago }.reverse.first(10)
      end
    else
      []
    end
  end

  def load_overdue_items
    @overdue_count = Document.where('Entry_Date < ? AND final = 0', 30.days.ago).count
  end

  def load_analytics
    # Stub
  end

  def load_fee_revenue
    @fee_revenue = FeeRevenue.snapshot(grain: params[:fees], as_of: params[:fees_on], compare_to: params[:fees_vs])
  end

  def load_all_pipeline
    @pipeline_stats = { building: Building.where(status: [0,1,2,3,4]).count, electric: Electric.where(status: [0,1,2,3,4]).count, plumbing: Plumbing.where(status: [0,1,2,3,4]).count }
  end

  def load_inspector_pipeline
    models = current_user.inspector_permit_models
    return if models.empty?

    created_by_filter = current_user.email.presence || current_user.name
    preview = ContractorPermitQuery::PREVIEW

    @draft_permits, @draft_count = pipeline_preview(models) { |model|
      model.where(status: 0).where("Permit LIKE ?", "APP%").where(created_by: created_by_filter)
    }
    @submitted_permits, @submitted_permits_count = pipeline_preview(models) { |model|
      model.where(status: 1).where("Permit LIKE ?", "APP%")
    }
    @under_review_permits, @under_review_count = pipeline_preview(models) { |model|
      model.where(status: 2).where("Permit LIKE ?", "APP%")
    }
    @payment_required_permits, @payment_required_count = pipeline_preview(models) { |model|
      model.where(status: [4, 8]).where("Permit LIKE ?", "APP%")
    }
    @approved_count = @payment_required_count
    @approved_permits = @payment_required_permits
    @open_permits, @open_permits_total = pipeline_preview(models) { |model|
      model.where.not("Permit LIKE ?", "APP%").where.not(status: ContractorPermitQuery::CLOSED_STATUSES)
    }
    overdue = Document.where("Entry_Date < ? AND (Final IS NULL OR Final = 0) AND Inspector = ?", Date.current, current_user.name)
    @overdue_documents_count = overdue.count
    @overdue_documents = overdue.order(Entry_Date: :asc).limit(preview)
    expired = Cofo.where("Date_Expires < ? AND (Final IS NULL OR Final = 0)", Date.current)
    @expired_cos_count = expired.count
    @expired_cos = expired.order(Date_Expires: :asc).limit(preview)
    expired_ci = Certinspection.expired
    @expired_cis_count = expired_ci.count
    @expired_cis = expired_ci.order(Date_Issued: :asc, id: :asc).limit(preview)
  end

  def pipeline_preview(models, preview = ContractorPermitQuery::PREVIEW)
    scopes = models.map { |model| yield(model) }
    count = scopes.sum(&:count)
    rows = scopes.flat_map { |scope| scope.order(updated_at: :desc).limit(preview).to_a }
    list = rows.sort_by { |permit| permit.updated_at || Time.at(0) }.reverse.first(preview)
    [list, count]
  end

  def load_scheduled_inspections
    list = DashboardInspectionQuery.for_staff(current_user)
    @scheduled_inspections_total = list.size
    @scheduled_inspections = list.first(DashboardInspectionQuery::PREVIEW)
  end
end
