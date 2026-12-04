class WorkflowsController < ApplicationController
  PERMITTED_RECORD_TYPES = %w[Building Electric Plumbing].freeze

  before_action :check_workflow_access
  before_action :set_record, only: [:show, :update, :available_transitions]

  def dashboard
    @workflows = Workflow.respond_to?(:active) ? Workflow.active.includes(:steps) : Workflow.all
    if current_user
      @overdue_items = current_user.assigned_permits.overdue
      @pending_actions = current_user.assigned_permits.requires_attention
      @recent_activity = StatusHistory.where(changed_by: current_user).recent.limit(10)
    else
      @overdue_items = []
      @pending_actions = []
      @recent_activity = []
    end
  end

  def show
    @available_transitions = WorkflowService.new(@record).available_transitions(current_actor)
    @status_history = @record.status_histories.order(created_at: :desc)
    @current_step = @record.current_step
    @deadlines = @record.calculate_deadlines
  end

  def update
    authorize! :update, @record
    transition_to = params[:transition_to]
    reason = params[:reason]

    workflow_service = WorkflowService.new(@record)

    if workflow_service.transition_with_validation(transition_to.to_sym, current_actor, reason)
      flash[:success] = "Successfully transitioned to #{transition_to.humanize}"
    else
      flash[:error] = "Transition failed: #{workflow_service.errors.join(', ')}"
    end
    redirect_to workflow_path(record_type: @record.class.name, id: @record.id)
  end

  def available_transitions
    transitions = WorkflowService.new(@record).available_transitions(current_actor)

    render json: {
      transitions: transitions,
      current_status: @record.status,
      can_transition: transitions.present?
    }
  end

  def bulk_update
    unless user_signed_in?
      redirect_to new_user_session_path, alert: "Staff access required." and return
    end

    records = Array(params[:record_ids]).filter_map do |id|
      record_class, record_id = id.to_s.split(":")
      next unless PERMITTED_RECORD_TYPES.include?(record_class)

      record_class.constantize.find_by(id: record_id)
    end

    transition_to = params[:transition_to]
    reason = params[:reason]

    successful = []
    failed = []

    records.each do |record|
      next unless can?(:update, record)

      workflow_service = WorkflowService.new(record)
      if workflow_service.transition_with_validation(transition_to.to_sym, current_actor, reason)
        successful << record
      else
        failed << record
      end
    end

    flash[:success] = "#{successful.count} records successfully transitioned"
    flash[:error] = "#{failed.count} records failed to transition" if failed.any?

    redirect_to workflow_dashboard_path
  end

  private

  def current_actor
    current_user || current_contractor
  end

  def check_workflow_access
    return if user_signed_in? || contractor_signed_in?

    redirect_to new_contractor_session_path, alert: "Please log in to access workflows."
  end

  def set_record
    unless PERMITTED_RECORD_TYPES.include?(params[:record_type].to_s)
      raise ActionController::BadRequest, "Invalid record type"
    end

    @record = params[:record_type].constantize.find(params[:id])
    authorize_workflow_record_access(@record)
  end

  def authorize_workflow_record_access(record)
    authorize! :read, record
  rescue CanCan::AccessDenied
    redirect_to root_path, alert: "You don't have permission to access this workflow."
  end
end
