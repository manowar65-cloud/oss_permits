# Methods added to this helper will be available to all templates in the application.
module ApplicationHelper
  
  include Pagy::Frontend

  def inspections_ics_feed_path_for(user)
    return unless user

    user.ensure_ics_feed_token!
    feed_inspections_path(feed: user.id, code: user.ics_feed_token)
  end

  def inspections_ics_webcal_url_for(user)
    return unless user

    user.ensure_ics_feed_token!
    feed_inspections_url(feed: user.id, code: user.ics_feed_token, format: :ics, protocol: "webcal")
  end

  def permit_receipt_payment(permit)
    completed_payment_for(permit)
  end

  def completed_payment_for(record)
    return unless record.respond_to?(:payments)

    record.payments.completed.order(processed_at: :desc, id: :desc).first
  end

  def record_paid?(record)
    return false unless record
    return true if completed_payment_for(record)
    return true if record.respond_to?(:Payment_Date) && record.Payment_Date.present?
    if record.has_attribute?(:Paid) && ActiveModel::Type::Boolean.new.cast(record[:Paid])
      return true
    end

    status = record.respond_to?(:read_status) ? record.read_status.to_i : nil
    return false if status == 8
    return true if [9, 10, 11].include?(status)
    return true if record.is_a?(Certinspection) && record.Date_Issued.present?

    false
  end

  def staff_enter_payment?(record)
    return false if record_paid?(record)

    case record
    when Building, Electric, Plumbing
      record.read_status.to_i == 8
    when Certinspection
      record.awaiting_payment?
    else
      true
    end
  end

  def record_receipt_href(record)
    return unless record_paid?(record)

    if (pay = completed_payment_for(record))
      return receipt_payment_path(pay)
    end

    case record
    when Electric
      electric_receipt_permit_path(record)
    when Building
      building_receipt_permit_path(record)
    when Plumbing
      plumbing_receipt_permit_path(record)
    when Cofo
      receipt_cofo_path(record, view: "PDF")
    when Certinspection
      receipt_certinspection_path(record, view: "PDF")
    end
  end

  def paymentable_record_path(record)
    return payments_path if record.blank?

    case record
    when Building, Electric, Plumbing
      permit_path(record, Permit_Type: record.class.name)
    when Inspection
      inspection_path(record)
    when Ticket
      ticket_path(record)
    when Cofo
      cofo_path(record)
    when Certinspection
      certinspection_path(record)
    else
      payments_path
    end
  end

 def toggle_direction(column)
    params[:sort_2] == column && params[:direction] == "asc" ? "desc" : "asc"
 end

 def sortable(column, title,type )
    title ||= column.titleize  

   if type =="Electric"
    css_class =  (column  ==  electric_sort_column) ? "current #{sort_direction}" : nil
    direction = (column  == electric_sort_column && sort_direction == "asc") ? "desc" : "asc"
   end
   if type =="Building"
   
    css_class = (column ==  building_sort_column) ? "current #{sort_direction}" : nil
    direction = (column ==  building_sort_column && sort_direction == "asc") ? "desc" : "asc"
   end
     if type =="Plumbing/Gas"

    css_class = (column == plumbing_sort_column) ? "current #{sort_direction}" : nil
    direction = (column == plumbing_sort_column && sort_direction == "asc") ? "desc" : "asc"
   end
    if type =="CI" or type == "Assessors" or type == "Documents" or type == "CO"
         css_class = (column == sort_column) ? "current #{sort_direction}" : nil
         direction = (column == sort_column && sort_direction == "asc") ? "desc" : "asc"
    end
   
    link_to title, {:sort => column, :direction => direction, :Permit_Type => type}, {:class => css_class}
  end   
  

def render_money(sum)
  number_to_currency(sum)
end

def number_to_currency(number, options = {})
  options[:locale] ||= I18n.locale
  super(number, options)
end

  def link_to_add_fields(name, f, association)
    new_object = f.object.class.reflect_on_association(association).klass.new
    fixtures = nil
    if association.to_s == 'permitfixtures'
      fixtures = defined?(@plumbing_fixtures) && @plumbing_fixtures.present? ? @plumbing_fixtures : Plumbingfixture.all.order(:Name)
    end
    
    partial_name = case association.to_s
                   when 'permitfixtures' then 'permits/permitfixture_fields'
                   when 'buildinggroups' then 'permits/buildinggroup_fields'
                   else "permits/#{association.to_s.singularize}_fields"
                   end
    
    fields = f.fields_for(association, new_object, child_index: "new_#{association}") do |builder|
      render(partial: partial_name, locals: { f: builder, plumbing_fixtures: fixtures, disable: false })
    end
    link_to(name, '#', data: { content: fields, turbo: false, association: association }, class: "add_fields_link")
  end

    def link_to_remove_fields(name, f)
      f.hidden_field(:_destroy) + link_to(name, '#', class: "remove_fields_link")
    end

    # Workflow helper methods
    def human_status_name(status)
      # Handle both integer and string status values
      status_value = if status.is_a?(String)
                       # Convert string to integer using current workflow statuses
                      statuses = { "draft" => 0, "submitted" => 1, "under_review" => 2, "request_info" => 3,
                                  "approved" => 4, "pending_inspection" => 5, "inspection_scheduled" => 6, "inspection_completed" => 7,
                                  "payment_required" => 8, "paid" => 9, "issued" => 10,
                                  "closed" => 11, "rejected" => 12, "expired" => 13 }
                       statuses[status] || status
                     else
                       status
                     end

       case status_value
       when 0 then 'Draft'
       when 1 then 'Submitted'
       when 2 then 'Under Review'
       when 3 then 'Request Info'
       when 4 then 'Approved'
       when 5 then 'Pending Inspection'
       when 6 then 'Inspection Scheduled'
       when 7 then 'Inspection Completed'
       when 8 then 'Payment Required'
       when 9 then 'Paid'
       when 10 then 'Issued'
       when 11 then 'Closed'
       when 12 then 'Rejected'
       when 13 then 'Expired'
       else 'Unknown'
       end
    end

    def staff_dashboard_permit_type
      return "Building" if current_user&.has_role?("Building") || current_user&.has_role?("building")
      return "Plumbing" if current_user&.has_role?("Plumbing/Gas") || current_user&.has_role?("Plumbing") || current_user&.has_role?("plumbing") || current_user&.has_role?("Gas") || current_user&.has_role?("gas")
      "Electric"
    end

    def permit_dashboard_type(permit)
      klass = permit.class.name.demodulize
      return klass unless klass == "Plumbing"

      typed = permit.try(:Permit_Type).to_s.strip
      return "Gas" if typed == "Gas"

      "Plumbing"
    end

    def contractor_dashboard_permit_type
      type = current_contractor&.LicenseType.to_s
      return "Building" if type == "Building"
      return "Plumbing" if %w[Plumbing Gas Plumbing/Gas].include?(type)

      klass = current_contractor&.LicenseClass.to_s
      return "Building" if klass.match?(/supervisor|architect|builder/i)
      return "Plumbing" if klass.match?(/plumb|gas/i)

      "Electric"
    end

    def dashboard_permit_type
      contractor_signed_in? ? contractor_dashboard_permit_type : staff_dashboard_permit_type
    end

    def new_trade_permit_type
      type = current_contractor&.LicenseType.to_s
      return "Building" if type == "Building"
      return "Gas" if type == "Gas"
      return "Plumbing" if %w[Plumbing Plumbing/Gas].include?(type)

      klass = current_contractor&.LicenseClass.to_s
      return "Building" if klass.match?(/supervisor|architect|builder|\bcs\b/i)
      return "Gas" if klass.match?(/\b(mg|jg)\b|gas/i)
      return "Plumbing" if klass.match?(/plumb|\bmp\b|\bjp\b/i)

      "Electric"
    end

    def can_start_permit_from_building?
      %w[Electric Plumbing Gas].include?(new_trade_permit_type)
    end

    def start_trade_permit_type
      %w[Electric Plumbing Gas].include?(params[:start].to_s) ? params[:start].to_s : nil
    end

    def staff_permit_reviewer?
      current_user&.staff_permit_reviewer?
    end

    def staff_new_inspection_menu?
      user_signed_in? && !contractor_signed_in? && (can?(:create, Inspection) rescue false)
    end

    def ci_due_this_month?
      Certinspection.due_this_month.exists?
    rescue
      false
    end

    def permit_edit_menu?(permit)
      return false unless permit && (can?(:edit, permit) rescue false)
      return true unless contractor_signed_in?

      permit.status.to_i.zero?
    end

    def dashboard_inspection_status(inspection)
      return "Passed" if inspection.Pass
      return "Failed" if inspection.Fail
      return "Today" if inspection.ApptStart && inspection.ApptStart.to_date == Date.current
      return "Ongoing" if inspection.ApptStart && inspection.ApptStart < Time.current
      "Scheduled"
    end

    def dashboard_inspection_view_path(inspection)
      if user_signed_in?
        return inspection_path(inspection)
      end

      type = inspection.permitType.to_s
      type = "Electric" if type.blank?
      record = case type
               when "Building" then Building.find_by(Permit: inspection.Permit)
               when "Plumbing", "Gas", "Plumbing/Gas" then Plumbing.find_by(Permit: inspection.Permit)
               else Electric.find_by(Permit: inspection.Permit)
               end
      record ? permit_path(record, Permit_Type: type) : inspections_path
    end

    def dashboard_status_index_path(filter, permit_type: nil)
      extras = { Permit_Type: permit_type.presence || dashboard_permit_type }
      case filter.to_s
      when "open" then extras[:open] = 1
      when "draft" then extras[:status] = "draft"
      when "submitted" then extras[:status] = "submitted"
      when "under_review" then extras[:status] = "under_review"
      when "payment" then extras[:status] = "payment_required"
      when "approved" then extras[:status] = "approved"
      end
      permits_path(extras)
    end

    def permits_index_params(extra = {})
      current = { Permit_Type: @permit_type || params[:Permit_Type] }
      current[:open] = 1 if params[:open].to_s == "1"
      current[:status] = params[:status] if params[:status].present?
      current[:start] = start_trade_permit_type if start_trade_permit_type
      current.merge(extra)
    end

    def dashboard_view_all_link(label, count, filter, counts_by_type: nil)
      by_type = (counts_by_type || {}).select { |_type, total| total.to_i.positive? }
      if by_type.size > 1
        content_tag(:div, class: "portal-view-all") do
          safe_join(
            by_type.sort.map do |type, total|
              link_to(
                "View all #{type} (#{total})",
                dashboard_status_index_path(filter, permit_type: type),
                class: "btn btn-sm btn-outline-primary"
              )
            end
          )
        end
      elsif count.to_i > ContractorPermitQuery::PREVIEW
        type = by_type.keys.first
        content_tag(:div, class: "portal-view-all") do
          link_to(
            "View all #{label} (#{count})",
            dashboard_status_index_path(filter, permit_type: type),
            class: "btn btn-sm btn-outline-primary"
          )
        end
      end
    end

    def status_key(status)
      # Handle both integer and string status values
      status_value = if status.is_a?(String)
                       # Convert string to integer using Workflowable.statuses mapping
                       statuses = { "draft" => 0, "submitted" => 1, "under_review" => 2, "approved" => 3,
                                   "paid" => 4, "issued" => 5, "closed" => 6, "rejected" => 7, "expired" => 8 }
                       statuses[status] || status
                     else
                       status
                     end

      case status_value
      when 0 then 'draft'
      when 1 then 'submitted'
      when 2 then 'under_review'
      when 3 then 'approved'
      when 4 then 'paid'
      when 5 then 'issued'
      when 6 then 'closed'
      when 7 then 'rejected'
      when 8 then 'expired'
      else 'unknown'
      end
    end

    def workflow_status_color(status)
      # Handle both integer and string status values
      status_key = if status.is_a?(String)
                     # Convert string to key using mapping
                     statuses = { "draft" => "draft", "submitted" => "submitted", "under_review" => "under_review",
                                 "request_info" => "request_info", "approved" => "approved", "payment_required" => "payment_required",
                                 "paid" => "paid", "issued" => "issued", "pending_inspection" => "pending_inspection",
                                 "inspection_scheduled" => "inspection_scheduled", "inspection_completed" => "inspection_completed",
                                 "closed" => "closed", "rejected" => "rejected", "expired" => "expired" }
                     statuses[status] || status
                   else
                     # Handle integer values
                       case status
                       when 0 then 'Draft'
                       when 1 then 'Submitted'
                       when 2 then 'Under Review'
                       when 3 then 'Request Info'
                       when 4 then 'Approved'
                       when 5 then 'Pending Inspection'
                       when 6 then 'Inspection Scheduled'
                       when 7 then 'Inspection Completed'
                       when 8 then 'Payment Required'
                       when 9 then 'Paid'
                       when 10 then 'Issued'
                       when 11 then 'Closed'
                       when 12 then 'Rejected'
                       when 13 then 'Expired'
                       else 'Unknown'
                       end
                   end

      case status_key
      when 'draft'
        '#6c757d' # gray
      when 'submitted'
        '#007bff' # blue
      when 'under_review'
        '#ffc107' # yellow
      when 'request_info'
        '#17a2b8' # cyan
      when 'approved'
        '#28a745' # green
      when 'pending_inspection'
        '#fd7e14' # orange
      when 'inspection_scheduled'
        '#e83e8c' # pink
      when 'inspection_completed'
        '#6610f2' # indigo
      when 'payment_required'
        '#fd7e14' # orange
      when 'paid'
        '#6f42c1' # purple
      when 'issued'
        '#20c997' # teal
      when 'closed'
        '#17a2b8' # cyan
      when 'rejected'
        '#dc3545' # red
      when 'expired'
        '#6c757d' # gray
      else
        '#6c757d' # default gray
      end
    end

    def workflow_progress_percentage(permit)
      return 0 unless permit.current_workflow

      total_steps = permit.current_workflow.workflow_steps.count
      return 0 if total_steps.zero?

      # Get the status name for the integer status
      status_name = case permit.status
                    when 0 then 'draft'
                    when 1 then 'submitted'
                    when 2 then 'under_review'
                    when 3 then 'pending_inspection'
                    when 4 then 'inspection_scheduled'
                    when 5 then 'inspection_completed'
                    when 6 then 'pending_approval'
                    when 7 then 'approved'
                    when 8 then 'payment_required'
                    when 9 then 'paid'
                    when 10 then 'issued'
                    when 11 then 'rejected'
                    when 12 then 'expired'
                    else nil
                    end

      current_step_order = permit.current_workflow.workflow_steps
        .where(permit_status_id: PermitStatus.find_by(name: status_name)&.id)
        .pluck(:step_order)
        .first || 0

      ((current_step_order.to_f / total_steps) * 100).round
    end

end



