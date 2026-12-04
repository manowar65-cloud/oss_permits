class InspectionsController < ApplicationController
  # GET /inspections
  # GET /inspections.xml
  include Pagy::Backend
 before_action :authenticate_user!
 skip_before_action :authenticate_any!, only: :feed, raise: false
 skip_before_action :authenticate_user!, only: :feed, raise: false
 before_action :authorize_inspection_access, only: [:show, :edit, :update, :destroy]
include Geokit::Geocoders

 helper_method :sort_column, :sort_direction, :get_inspections, :generate_ical  
  
  def sort_direction  
  %w[asc desc].include?(params[:direction]) ?  params[:direction] : "asc"  
  end 
  
 def sort_column
    Inspection.column_names.include?(params[:sort]) ? params[:sort] : "Permit"
 end

  def authorize_inspection_access
    @inspection = Inspection.find(params[:id])
    authorize! :manage, @inspection
  end


 def generate_ical
    cal = Icalendar::Calendar.new
    cal.append_custom_property("METHOD", "PUBLISH")  # Use append_custom_property; remove redundant cal.publish if this suffices
    cal.version = "2.0"  # Sets VERSION property; remove your conflicting custom_property("VERSION", "1.0")

    @inspections.each do |inspection|
      event = Icalendar::Event.new

      event.append_custom_property("ORGANIZER", "mailto:#{Appsetting.first&.Util_Email.presence || 'inspections@localhost'}")
      event.append_custom_property("X-WR-TIMEZONE;VALUE=TEXT", "US/Eastern")
      event.sequence = inspection.Sequence
      event.uid = inspection.id.to_s

      if inspection.ApptStart
        # Wrap in Values::DateTime for better compatibility; assumes local time (add {'tzid' => 'US/Eastern'} if needed)
        event.dtstart = Icalendar::Values::DateTime.new(inspection.ApptStart.strftime("%Y%m%dT%H%M%S"))
        event.dtend = Icalendar::Values::DateTime.new(inspection.ApptEnd.strftime("%Y%m%dT%H%M%S"))
      end

      event.summary = inspection.InspectionType
      event.description = inspection.PermitDescription.to_s + '\n' + "http://#{request.host_with_port}/inspections/show/#{inspection.id}"
      event.location = "#{inspection.Street_Number} #{inspection.ApptLocation}"
      event.url = "http://#{request.host_with_port}/inspections/show/#{inspection.id}"

      cal.add_event event  # Use add_event
    end

    cal.publish  # This sets METHOD:PUBLISH if not already set; keep if you need it for publishing logic
    cal.to_ical
  end

  def feed
    user = User.find_by(id: params[:feed])
    unless user&.ics_feed_token_matches?(params[:code])
      head :forbidden
      return
    end

    @inspections = Inspection.where("Inspector = ? and ApptStart > ?", user.name, Time.now - 30.days)
    ics_content = generate_ical
    response.headers['Content-Type'] = 'text/calendar; charset=UTF-8'
    response.headers['Content-Disposition'] = 'inline; filename="inspections.ics"'
    render plain: ics_content
  end

  def export_event
    inspection = Inspection.find(params[:id])

    @calendar = Icalendar::Calendar.new
    event = Icalendar::Event.new

    if inspection.Exported
      @calendar.append_custom_property("METHOD", params[:method])
    else
      inspection.Exported = true  # Note: This should be saved; add inspection.save if not handled elsewhere
      @calendar.append_custom_property("METHOD", "PUBLISH")
    end

    event.append_custom_property("ORGANIZER", "mailto:#{Appsetting.first&.Util_Email.presence || 'inspections@localhost'}")
    event.append_custom_property("X-WR-TIMEZONE;VALUE=TEXT", "US/Eastern")
    event.sequence = inspection.Sequence
    event.uid = inspection.id.to_s

    # Wrap in Values::DateTime
    event.dtstart = Icalendar::Values::DateTime.new(inspection.ApptStart.strftime("%Y%m%dT%H%M%S"))
    event.dtend = Icalendar::Values::DateTime.new(inspection.ApptEnd.strftime("%Y%m%dT%H%M%S"))

    event.summary = inspection.InspectionType
    event.description = inspection.PermitDescription + '\n' + " http://#{request.host_with_port}/inspections/show/#{inspection.id}"
    event.location = "#{inspection.Street_Number} #{inspection.ApptLocation}"
    event.url = "http://#{request.host_with_port}/inspections/show/#{params[:id]}"

    @calendar.add_event event

    headers['Content-Type'] = "text/calendar; charset=UTF-8"
    @calendar.publish

    # ... (unchanged commented-out code for file/email)

    # Use layout: false, plain: for Rails 8
    render layout: false, plain: @calendar.to_ical
  end

  def today
    sort = "ApptStart"
    inspector = current_user.name
    @today = params[:month] ? Date.parse(params[:month]) : Date.current
    search_by = "1"
    if !params[:search]
      search = Date.current.strftime("%Y-%m-%d")
      Rails.logger.debug "Default search set to: #{search}"
    else
      search = params[:search]
    end

    @inspections = Inspection.search(inspector, search_by, search, params[:page], sort)
    Rails.logger.debug "Found #{@inspections.count} inspections for today"
    @inspections.each do |i|
      Rails.logger.debug "Inspection: #{i.Permit} at #{i.ApptLocation}, coords: #{i.latitude}, #{i.longitude}"
      next if i.coordinates_valid?

      Rails.logger.debug "Geocoding inspection #{i.id}"
      i.geocode_if_needed
      i.save if i.changed?
    end
   
    respond_to do |format|
      format.html # index.html.erb
      format.xml  { render :xml => @inspections }
    end
  end




def calendar
  @today = params[:month] ? Date.parse(params[:month]) : Date.today

end

def get_inspections
  inspector = current_user.name
  @today = params[:month] ? Date.parse(params[:month]) : Date.today

  start_time = DateTime.parse(params['start'])
  end_time = DateTime.parse(params['end'])

   @inspections = Inspection.where("ApptStart >= ? AND ApptStart <= ? AND Inspector = ?", start_time, end_time, inspector).order('ApptStart')

  inspections = []
  @inspections.each do |inspection|
    inspections << {
      id: inspection.id,
      start: inspection.ApptStart.strftime('%Y-%m-%dT%H:%M'),
      end: inspection.ApptEnd.strftime('%Y-%m-%dT%H:%M'),
      title: "#{inspection.InspectionType} at #{inspection.Street_Number} #{inspection.ApptLocation}",
      description: inspection.PermitDescription,
      url: "/inspections/#{inspection.id}",
      className: 'calendar_popup',  # Updated from :class to :className for FullCalendar v6
      allDay: false
    }
  end

  render json: inspections
end

def weekly 
   inspector = current_user.name

   @today = params[:month] ? Date.parse(params[:month]) : Date.today

   start_date = @today.beginning_of_month
   end_date = @today.end_of_month

   @inspections = Inspection.where("ApptStart >= ? AND ApptStart <= ? AND Inspector = ?", start_date, end_date, inspector).order('ApptStart')

   respond_to do |format|
     format.html
     format.json {
       inspections_json = @inspections.map do |inspection|
         {
           id: inspection.id,
           start: inspection.ApptStart.strftime('%Y-%m-%dT%H:%M'),
           end: inspection.ApptEnd.strftime('%Y-%m-%dT%H:%M'),
           title: "#{inspection.InspectionType} at #{inspection.Street_Number} #{inspection.ApptLocation}",
           description: inspection.PermitDescription,
           url: "/inspections/#{inspection.id}",
           className: 'calendar_popup',
           allDay: false
         }
       end
       render json: inspections_json
     }
   end
end

 
  def index
  

    @today = params[:month] ? Date.parse(params[:month]) : Date.today

    inspector = current_user.name

 if params[:Map_Lot]
     @inspections = Inspection.where(Parcel: params[:Map_Lot])
      @pagy, @inspections = pagy(@inspections, items: 15)
     else
    @inspections = Inspection.search( inspector,params[:search_by],params[:search],params[:page],sort_column + ' ' + sort_direction)
 end
       @pagy, @inspections = pagy(@inspections, items: 15)

    # For JSON requests (calendar), filter by the requested date range
    if request.format.json?
      if params[:start].present? && params[:end].present?
        start_date = DateTime.parse(params[:start])
        end_date = DateTime.parse(params[:end])
      else
        start_date = Date.today.beginning_of_month - 1.month
        end_date = Date.today.end_of_month + 1.month
      end
      @inspections = Inspection.where("ApptStart >= ? AND ApptStart <= ? AND Inspector = ?", start_date, end_date, inspector).order('ApptStart')
    end
     respond_to do |format|
       format.html # index.html.erb
       format.xml  { render :xml => @inspections }
       format.json {
         inspections_json = @inspections.map do |inspection|
           {
             id: inspection.id,
             start: inspection.ApptStart.strftime('%Y-%m-%dT%H:%M'),
             end: inspection.ApptEnd.strftime('%Y-%m-%dT%H:%M'),
             title: "#{inspection.InspectionType} at #{inspection.Street_Number} #{inspection.ApptLocation}",
             description: inspection.PermitDescription,
             url: "/inspections/#{inspection.id}",
             className: 'calendar_popup',
             allDay: false
           }
         end
         render json: inspections_json
       }
       format.mobile
     end
  end

  # GET /inspections/1
  # GET /inspections/1.xml

  def show
    @today = params[:month] ? Date.parse(params[:month]) : Date.today

     @inspection = Inspection.find(params[:id])
     @attachment = @inspection.attachments
     @inspectiontypes = InspectionType.order( :Type)

     unless @inspection.coordinates_valid?
       @inspection.geocode_if_needed
       @inspection.save if @inspection.changed?
     end

     # Set @permit for workflow status display
     @permit = find_permit_for_inspection(@inspection)

     # Keep existing logic for Service inspections
     if @inspection.InspectionType == "Service" and @inspection.Pass == true
        @permit = Electric.where( "Permit = ? ","#{@inspection.Permit}" ).first
     end
     respond_to do |format|
       format.html # show.html.erb
       format.xml  { render :xml => @inspection }
       format.mobile { render :html }  # Render HTML for mobile
     end
  end

  # GET /inspections/new
  # GET /inspections/new.xml

  def new
    if params[:Permit_Type] == "Plumbing" || params[:Permit_Type] == "Gas"
       params[:Permit_Type] = "Plumbing/Gas"
       @permit = Plumbing.where("Permit = ?", params[:MyPermit]).first
    elsif params[:Permit_Type] == "Electric"
       @permit = Electric.where("Permit = ?", params[:MyPermit]).first
    elsif params[:Permit_Type] == "Building"
       @permit = Building.where("Permit = ?", params[:MyPermit]).first
    elsif params[:Permit_Type] == "CI"
       @permit = Certinspection.where("Permit = ?", params[:MyPermit]).first
       return unless require_ci_payment_before_inspection!(@permit)
    elsif params[:Permit_Type] == "Ticket"
       @permit = Ticket.where("Permit = ?", params[:MyPermit]).first
    end

    @inspectiontypes = InspectionType.order(:Type)

    @today = (params[:month] ? Date.parse(params[:month]) : Date.current).to_date # Ensure Date object
    Rails.logger.debug "In new action: @today class = #{@today.class}, value = #{@today}"
    week_schedule

    @inspection = Inspection.new
    prefill_inspection_from_source(@inspection)
    if params[:appt_start].present? && params[:appt_end].present?
      @inspection.ApptStart = DateTime.parse(params[:appt_start])
      @inspection.ApptEnd = DateTime.parse(params[:appt_end])
    end
    respond_to do |format|
      format.html # new.html.erb
      format.xml  { render :xml => @inspection }
      format.mobile
    end
  end



  # GET /inspections/1/edit
  def edit
   @today = params[:month] ? Date.parse(params[:month]) : Date.today
   if params[:Permit_Type] == "Plumbing/Gas"
     params[:Permit_Type] = params[:Permit_Type]
      @permit = Plumbing.where(Permit: params[:MyPermit]).first
   end

   if params[:Permit_Type] == "Electric"
    @permit = Electric.where(Permit: params[:MyPermit]).first
   end

   if params[:Permit_Type] == "Building"
    @permit = Building.where(Permit: params[:MyPermit]).first
   end

   if params[:Permit_Type] == "CI"
    @permit = Certinspection.where(Permit: params[:MyPermit]).first
   end

    if params[:Permit_Type] == "Ticket"
      @permit = Ticket.find_by(Permit: params[:MyPermit])
    end

    @inspectiontypes = InspectionType.order( :Type)
  
    @inspection = Inspection.find(params[:id])
    @user = User.where("name = ?", current_user.name).first


  end
 
  def create
    @permitnumber = Permitnumber.find(1)
    @inspectiontypes = InspectionType.order(:Type)

    # Pre-set the association based on Permit_Type and MyPermit
    @inspection = Inspection.new
    permit = params[:MyPermit] || (params[:inspection] && params[:inspection][:Permit])
    permit_type = params[:Permit_Type] || (params[:inspection] && params[:inspection][:permitType])
    Rails.logger.debug "Creating inspection with Permit: #{permit}, Permit_Type: #{permit_type}"

    @permit ||= find_permit_for_inspection_type(permit, permit_type) if permit && permit_type
    return unless require_ci_payment_before_inspection!(@permit)
    prefill_inspection_from_source(@inspection)
    if @permit && @inspection.InspectionType.blank?
      @inspection.InspectionType = "Final"
    end

    # Temporarily disable associations for testing
    # case permit_type
    # when "Electric"
    #   @inspection.electric_permit = Electric.find_by(Permit: permit) if permit
    # when "Building"
    #   @inspection.building_permit = Building.find_by(Permit: permit) if permit
    # when "Plumbing", "Gas", "Plumbing/Gas"
    #   @inspection.plumbing_permit = Plumbing.find_by(Permit: permit) if permit
    # when "Ticket"
    #   @inspection.ticket = Ticket.find_by(Permit: permit) if permit
    # end

    @inspection.assign_attributes(inspection_params)

    respond_to do |format|
      if @inspection.save
        flash[:notice] = "Inspection was successfully created."
        if @inspection.permitType == "Building"
          @building = Building.where(["Permit = ?", @inspection.Permit]).first
          if @inspection.InspectionType == "Final"
            @building.update_attribute(:Final_Co, @inspection.Pass)
          end
          if @inspection.InspectionType == "Temp Final"
            @building.update_attribute(:Temp_Co, @inspection.Pass)
          end
        end
        if @inspection.permitType == "Electric"
          @electric = Electric.where(["Permit = ?", @inspection.Permit]).first
          if @inspection.InspectionType == "Final"
            @electric.update_attribute(:Final_Co, @inspection.Pass)
          end
          if @inspection.InspectionType == "Temp Final"
            @electric.update_attribute(:Temp_Co, @inspection.Pass)
          end
        end
        if @inspection.permitType == "Plumbing" || @inspection.permitType == "Gas"
          @plumbing = Plumbing.where(["Permit = ?", @inspection.Permit]).first
          if @inspection.InspectionType == "Final"
            @plumbing.update_attribute(:Final_Co, @inspection.Pass)
          end
          if @inspection.InspectionType == "Temp Final"
            @plumbing.update_attribute(:Temp_Co, @inspection.Pass)
          end
        end
        if @inspection.permitType == "Ticket"
          @ticket = Ticket.where(["Permit = ?", @inspection.Permit]).first
          if @ticket && @inspection.InspectionType == "Final" && @inspection.Pass && @ticket.has_attribute?(:InspectionDate)
            @ticket.update_attribute(:InspectionDate, @inspection.ApptStart)
          end
        end
        apply_ci_passed_final!(@inspection)

        format.html { redirect_to(@inspection) }
        format.xml  { render :xml => @inspection, :status => :created, :location => @inspection }
        format.mobile { redirect_to(@inspection) }
      else
         Rails.logger.debug "Inspection save failed: #{@inspection.errors.full_messages}"
         format.html { render :action => "new" }
         format.xml  { render :xml => @inspection.errors, :status => :unprocessable_content }
         format.mobile { render :action => "new" }
      end
    end
  end

  # PUT /inspections/1
  # PUT /inspections/1.xml
  
  def update
    @permitnumber = Permitnumber.find(1)
    @inspection = Inspection.find(params[:id])
    @inspectiontypes = InspectionType.order( :Type)
     
    

    respond_to do |format|
   
        if @inspection.update(inspection_params)

           # Update permit fields and trigger workflow transitions
           if@inspection.permitType == "Building"
               @building = Building.where("Permit = ?", @inspection.Permit).first
               if @building && @inspection.InspectionType == "Final"
                 @building.update_attribute(:Final_Co , @inspection.Pass)
                 # Trigger workflow transition based on inspection result
                 trigger_workflow_on_inspection(@building, @inspection)
               end
               if @building && @inspection.InspectionType == "Temp Final"
                 @building.update_attribute(:Temp_Co , @inspection.Pass)
               end
           end
           if@inspection.permitType == "Electric"
                @electric = Electric.where("Permit = ?", @inspection.Permit).first
                if @electric && @inspection.InspectionType == "Final"
                  @electric.update_attribute(:Final_Co , @inspection.Pass)
                  # Trigger workflow transition based on inspection result
                  trigger_workflow_on_inspection(@electric, @inspection)
                end

           ## Send Service Request...

          if @inspection.InspectionType == "Service" and @inspection.Pass == true
                @permit = Electric.where("Permit = ?", @inspection.Permit).first

               if not @inspection.PMLPUtil_Number

                    checkyear
                    newpermit = newpermit("utility")
                    @inspection.PMLPUtil_Number = newpermit.to_s
                 if     @inspection.save
                         @permitnumber.utilnumber = @permitnumber.utilnumber+1
                         @permitnumber.save
                 end
               end
          # Send Service Request form.

                 send_service_request
           end

               if@inspection.InspectionType == "Temp Final" then  @electric.update_attribute(:Temp_Co ,@inspection.Pass)
               end
           end

          if@inspection.permitType == "Plumbing" or @inspection.permitType == "Gas"
               @plumbing = Plumbing.where("Permit = ?", @inspection.Permit).first
          if@inspection.InspectionType == "Final" then
            @plumbing.update_attribute(:Final_Co , @inspection.Pass)
            # Trigger workflow transition based on inspection result
            trigger_workflow_on_inspection(@plumbing, @inspection)
          end
          if@inspection.InspectionType == "Temp Final" then  @plumbing.update_attribute(:Temp_Co , @inspection.Pass)
               end
           end

          apply_ci_passed_final!(@inspection)
  
          
       


        flash[:notice] = 'Inspection was successfully updated.'
        format.html { redirect_to(@inspection)}
        format.xml  { head :ok }
        format.pdf  { print_service_request(@permit,@inspection)}
        format.mobile { redirect_to(@inspection)}
        else
         format.html { render :action => "edit" }
         format.xml  { render :xml => @inspection.errors, :status => :unprocessable_content }
      end
   end
  end


  # DELETE /inspections/1
  # DELETE /inspections/1.xml
 
 def destroy
  
    @inspection = Inspection.find(params[:id])
  
    @inspection.destroy
    flash[:notice] ="Inspection deleted"
    respond_to do |format|
      format.html { redirect_to(inspections_url) }
      format.xml  { head :ok }
          format.mobile { redirect_to(inspections_url) }
    end
  end

 def send_service_request ()
  
  x = Object.new.extend(ActionView::Helpers::NumberHelper)
   inspection = Inspection.find(params[:id])

         if inspection.InspectionType == "Service" and inspection.Pass == true
            permit = inspection.electric_permit
         end
  
            unless permit
              redirect_to inspections_path, alert: "No electric permit found for this service request."
              return
            end

            fields = {}
            Electric.content_columns.each do |column|
              fields[pdf_field_name(column.name)] = permit.send(column.name)
            end
            fields[:EUnderg] = "x" if permit.Existing_Service_Underground
            fields[:NUnderg] = "x" if permit.New_Service_Underground
            fields[:EOverHead] = "x" if permit.Existing_Service_Overhead
            fields[:NOverHead] = "x" if permit.New_Service_Overhead
            fields[:TemporaryService] = "x" if permit.Temporary_Service
            Inspection.content_columns.each do |column|
              fields[column.name] = inspection.send(column.name)
            end
            tmpfilename = sanitize_filename("File#{permit.id}_Service_Request.pdf")
            @tmpfile = File.join(Dir.tmpdir, tmpfilename)
            PdfFormFiller.fill(Rails.root.join("public", "Service_Request.pdf"), fields).write(@tmpfile)
        #view request or print
          if params[:menu] == "print" or params[:menu] == "email"
               send_file( @tmpfile, :type =>'application/pdf',:disposition => 'attachment', :sendfile => true)
          end
          #email request
          if params[:menu] == "email"
              if UserMailer.send_to_util(utilemail,@tmpfile).deliver

              inspection.update_attribute(:EmailSent , true)
              end
         end
 end



  def week_schedule
    inspector = current_user.name
    Rails.logger.debug "In week_schedule: @today class = #{@today.class}, value = #{@today}"
    monday_date = @today.monday
    Rails.logger.debug "Monday date: class = #{monday_date.class}, value = #{monday_date}"

    search = monday_date.strftime("%Y-%m-%d %H:%M:%S.%L") # Use strftime directly
    Rails.logger.debug "Monday search: #{search}"
    @inspections_mon = Inspection.where("ApptStart LIKE ? AND Inspector = ?", "%#{search}%", inspector).order('ApptStart')

    advanced_date = monday_date.advance(:days => 1)
    Rails.logger.debug "Advanced date (days: 1): class = #{advanced_date.class}, value = #{advanced_date}"
    search = advanced_date.strftime("%Y-%m-%d %H:%M:%S.%L")
    Rails.logger.debug "Tuesday search: #{search}"
    @inspections_tue = Inspection.where("ApptStart LIKE ? AND Inspector = ?", "%#{search}%", inspector).order('ApptStart')

    search = monday_date.advance(:days => 2).strftime("%Y-%m-%d %H:%M:%S.%L")
    @inspections_wed = Inspection.where("ApptStart LIKE ? AND Inspector = ?", "%#{search}%", inspector).order('ApptStart')

    search = monday_date.advance(:days => 3).strftime("%Y-%m-%d %H:%M:%S.%L")
    @inspections_thu = Inspection.where("ApptStart LIKE ? AND Inspector = ?", "%#{search}%", inspector).order('ApptStart')

    search = monday_date.advance(:days => 4).strftime("%Y-%m-%d %H:%M:%S.%L")
    @inspections_fri = Inspection.where("ApptStart LIKE ? AND Inspector = ?", "%#{search}%", inspector).order('ApptStart')
  end

  private

    def require_ci_payment_before_inspection!(permit)
      return true unless permit.is_a?(Certinspection)
      return true if permit.inspection_allowed?

      redirect_to certinspection_path(permit), alert: "Collect payment before scheduling the CI inspection."
      false
    end

    def apply_ci_passed_final!(inspection)
      return unless inspection.permitType == "CI"
      return unless inspection.InspectionType == "Final" && inspection.Pass

      ci = Certinspection.find_by(Permit: inspection.Permit)
      ci&.record_passed_final!(at: inspection.ApptStart)
    end

    def inspection_params
      params.require(:inspection).permit(:Permit, :permitType, :ApptStart, :ApptEnd, :ApptLocation, :Street_Number, :Unit, :Parcel, :Floor_Wing, :InspectionType, :Inspector, :Pass, :Fail, :ApptNotes, :PermitDescription, :Meter_Qty, :PMLPUtil_Number, :EmailSent)
    end

    def find_permit_for_inspection(inspection)
      return nil unless inspection.Permit && inspection.permitType

      case inspection.permitType
      when "Electric"
        Electric.find_by(Permit: inspection.Permit)
      when "Building"
        Building.find_by(Permit: inspection.Permit)
      when "Plumbing", "Gas", "Plumbing/Gas"
        Plumbing.find_by(Permit: inspection.Permit)
      else
        nil
      end
    end
    helper_method :find_permit_for_inspection

    def find_permit_for_inspection_type(permit_number, permit_type)
      return nil unless permit_number && permit_type

      case permit_type
      when "Electric"
        Electric.find_by(Permit: permit_number)
      when "Building"
        Building.find_by(Permit: permit_number)
      when "Plumbing", "Gas", "Plumbing/Gas"
        Plumbing.find_by(Permit: permit_number)
      when "Ticket"
        Ticket.find_by(Permit: permit_number)
      when "CI"
        Certinspection.find_by(Permit: permit_number)
      else
        nil
      end
    end

    def prefill_inspection_from_source(inspection)
      source = @permit
      source ||= find_permit_for_inspection_type(params[:MyPermit], params[:Permit_Type]) if params[:MyPermit].present?

      if source
        type = params[:Permit_Type].presence || inspection.permitType
        inspection.Permit = source.try(:Permit) if inspection.Permit.blank?
        inspection.permitType = type if inspection.permitType.blank?
        inspection.PermitDescription = source.try(:Description) || source.try(:description) if inspection.PermitDescription.blank?
        inspection.ApptLocation = source.try(:Street_Name) if inspection.ApptLocation.blank?
        copy_numeric_field(inspection, :Street_Number, source.try(:Street_Number))
        copy_numeric_field(inspection, :Unit, source.try(:Unit)) if source.respond_to?(:Unit)
        inspection.Parcel = source.try(:Parcel) if inspection.Parcel.blank?
      end

      parcel_no = params[:Parcel].presence || params[:parcel].presence || params[:Map_Lot].presence
      if parcel_no.present?
        assessor = Assessor.find_by(ACCOUNT_NO: parcel_no)
        if assessor
          inspection.Parcel = assessor.ACCOUNT_NO if inspection.Parcel.blank?
          street = assessor.STREET_NAME.presence
          inspection.ApptLocation = street if inspection.ApptLocation.blank? && street.present?
          copy_numeric_field(inspection, :Street_Number, assessor.try(:STREET_NUMBER))
        end
      end

      inspection.Inspector = current_user&.name if inspection.Inspector.blank?
    end

    def copy_numeric_field(inspection, attr, value)
      current = inspection.public_send(attr)
      empty = current.nil? || current == "" || current.to_i.zero?
      number = value.to_s[/\d+/]
      inspection.public_send("#{attr}=", number.to_i) if empty && number.present?
    end

    def trigger_workflow_on_inspection(permit, inspection)
      return unless permit.respond_to?(:aasm)

      # Only trigger workflow transitions for final inspections
      return unless inspection.InspectionType == "Final"

      begin
        if inspection.Pass == true
          if permit.may_complete_inspection?
            permit.complete_inspection!
            permit.save!
          end
          if permit.may_close?
            permit.close!
            permit.save!
          end
        elsif inspection.Fail == true
          # Inspection failed - mark as failed in workflow
          if permit.may_fail_inspection?
            permit.fail_inspection!
            permit.save!  # Save the permit after workflow transition
            Rails.logger.info("Permit #{permit.Permit} inspection failed - status: #{permit.aasm.current_state}")
          end
        end
      rescue AASM::InvalidTransition => e
        Rails.logger.warn("Invalid workflow transition for inspection #{inspection.id}: #{e.message}")
      rescue StandardError => e
        Rails.logger.error("Error triggering workflow for inspection #{inspection.id}: #{e.message}")
      end
    end

end
