class CertinspectionsController < ApplicationController
  include Pagy::Backend

     helper_method :receipt
     helper_method :certificate
     helper_method :application
     helper_method :sort_column, :sort_direction
     before_action :authorize_certinspection_access, only: [:show, :edit, :update, :destroy, :certificate, :receipt, :deactivate, :reactivate]


   def sort_direction
     %w[asc desc].include?(params[:direction]) ? params[:direction] : "asc"
   end

   def sort_column
     Certinspection.column_names.include?(params[:sort]) ? params[:sort] : "Date_Issued"
   end

   def authorize_certinspection_access
     @certinspection = Certinspection.find(params[:id])
     authorize! :read, @certinspection
   end

  def index
    @permit_type = "Certificate of Inspections"
    query = if params[:Map_Lot]
              Certinspection.where("Parcel = ?", params[:Map_Lot])
            elsif params[:expired].present?
              Certinspection.expired.order(Date_Issued: :asc, id: :asc)
            else
              Certinspection.search(
                params[:from], params[:to], params[:view], params[:search_by],
                params[:search], params[:search_by2], params[:search2], params[:search3],
                params[:page], "#{sort_column} #{sort_direction}", params[:sort_2]
              )
            end

            
    @model = query

    if search_pdf_request?
      records = query.limit(500).to_a
      send_search_pdf(
        "Certificate of Inspections",
        %w[Permit Parcel Street Description Fee],
        records.map { |ci|
          [ci.Permit, ci.Parcel, "#{ci.Street_Number} #{ci.Street_Name}".strip, ci.Description, ci.Fee]
        },
        filename: "certinspections-#{Date.today}.pdf"
      )
      return
    elsif params[:view] == "CSV"
      cols = "Parcel, Permit, Street_Name, Number, Street_Name, Description, Fee, Payment_Date, Check_Number"
      csv_data = convert_to_csv(query.limit(500), cols, "Certificate of Inspections")
      send_data(csv_data, type: "text/csv", filename: "certinspections.csv")
      return
    end

    @pagy, @certinspections = pagy(query, items: 20)
    @due_this_month_count = Certinspection.renewable_this_month.count
    respond_to do |format|
      format.html
      format.xml { render xml: @certinspections }
    end
  end

 


  def show
     # header and menu settings...
    @permit_type =   "Certificate of Inspections"
    @menu=[[""],["current"],[""],[""],[""]]

 
    @setting =Appsetting.first
    @usegroups = Usegroup.all.order('usegroup')
   
    @certinspection = Certinspection.find(params[:id])
    @inspection = Inspection.where("Permit = ? AND permitType = ?", @certinspection.Permit, 'CI').order('ApptStart')

 

   respond_to do |format|
      format.html # show.html.erb
      format.xml  { render :xml => @certinspection }
    end
  end

 
  def new
      # header and menu settings...
    @permit_type =   "Certificate of Inspections"
    

    @setting =Appsetting.first
   
    if params[:Parcel]
    @assessor = Assessor.where("ACCOUNT_NO = ?", params[:Parcel]).first
    end
    
    @usegroups = Usegroup.order( 'usegroup')
   
    if params[:Old_CI]

       @old_certinspection = Certinspection.find(params[:Old_CI])


        @certinspection = Certinspection.new(@old_certinspection.attributes.merge({:Permit => nil,
         
           :Inspection_Date => nil,
           :Date_Issued => nil,
           :Date_Expires => nil
          }))

      if  @old_certinspection.Notify_Year
      @certinspection.Notify_Year =  @old_certinspection.Notify_Year + 1
    end

    else
      @certinspection = Certinspection.new
    end
    
    respond_to do |format|
      format.html # new.html.erb
      format.xml  { render :xml => @certinspection }
    end
  end

  # GET /buildings/1/edit
  def edit
    # header and menu settings...
    @permit_type =   "Certificate of Inspections"
    @menu=[[""],["current"],[""],[""],[""]]
    
    @setting = Appsetting.first
   
    @usegroups = Usegroup.order('usegroup')
  
    @certinspection = Certinspection.find(params[:id])
 

  end

  # POST /buildings
  # POST /buildings.xml
  def renew_due
    authorize! :create, Certinspection
    created = []
    skipped = []
    Certinspection.transaction do
      checkyear
      raise ActiveRecord::RecordNotFound, "Permit numbers are not set up" unless Permitnumber.first

      Certinspection.renew_due! do |due|
        created << due.renew!
      rescue ActiveRecord::RecordInvalid => e
        skipped << "old CI #{due.Permit} (#{due.Street_Number} #{due.Street_Name}): #{e.record.errors.full_messages.to_sentence}"
        Rails.logger.warn("CI renew skipped #{due.Permit}: #{e.message}")
      end
    end
    if created.empty?
      notice = if skipped.any?
                 "None created. Skipped #{skipped.size}: #{skipped.first(8).join("; ")}"
               else
                 "None due this month."
               end
      redirect_to certinspections_path, notice: notice
    else
      send_data CiDueMailing.payment_letters_pdf(created, Appsetting.first),
                type: "application/pdf",
                disposition: "inline",
                filename: "ci-payment-letters-#{Date.current}.pdf"
    end
  end

  def deactivate
    authorize! :deactivate, @certinspection
    @certinspection.deactivate!(reason: params[:notes], by: current_user)
    redirect_to @certinspection, notice: "Certificate of Inspection was closed. It will not be renewed."
  rescue ArgumentError => e
    redirect_to @certinspection, alert: e.message
  end

  def reactivate
    authorize! :reactivate, @certinspection
    attrs = { inactive: false }
    if @certinspection.has_attribute?(:status)
      attrs[:status] = @certinspection.Date_Issued.present? ? Certinspection.statuses[:issued] : nil
    end
    @certinspection.update_columns(attrs)
    redirect_to @certinspection, notice: "Certificate of Inspection was reactivated."
  end

  def create
    
    @setting = Appsetting.first
    if params[:Parcel]
    @assessor = Assessor.where("ACCOUNT_NO = ?", params[:Parcel]).first
    end
    @usegroups = Usegroup.order( 'usegroup')
    
    @certinspection = Certinspection.new(certinspection_params)
    @permitnumber =Permitnumber.find(1)
    respond_to do |format|
      if @certinspection.save
         @permitnumber.cinumber = @permitnumber.cinumber+1
          @permitnumber.save
      #  flash[:notice] = 'Certificate of Inspection was successfully created.'
        format.html { redirect_to(@certinspection) }
        format.xml  { render :xml => @certinspection, :status => :created, :location => @certinspection }
      else
        format.html { render :action => "new" }
        format.xml  { render :xml => @certinspection.errors, :status => :unprocessable_content }
      end
    end
  end


  def update
 
     @setting = Appsetting.first
    @certinspection = Certinspection.find(params[:id])
    @usegroups = Usegroup.order('usegroup')
    
    

   respond_to do |format|
      if @certinspection.update(certinspection_params)
        flash[:notice] = "Certificate of Inspection was saved."
        format.html { redirect_to(@certinspection) }
        format.xml  { head :ok }
      else
      format.html { render :action => "edit" }
      format.xml  { render :xml => @certinspection.errors, :status => :unprocessable_content }
      end
    end
  end

  def destroy
   
    @certinspection = Certinspection.find(params[:id])
    @certinspection.destroy

    respond_to do |format|
      format.html { redirect_to(certinspections_url) }
      format.xml  { head :ok }
    end
  end

 #Print PDF Forms

   def receipt
   @certinspection = Certinspection.find(params[:id])
      data = OfficePdf.record_receipt(
        title: "Certificate of Inspection Receipt",
        record: @certinspection
      )
      if params[:view] != "PDF"
        tmpfilename = sanitize_filename("File#{@certinspection.id}_Receipt.pdf")
        @tmpfile = File.join(Dir.tmpdir, tmpfilename)
        File.binwrite(@tmpfile, data)
        print_files(cardprinter, cardbin, @tmpfile, "potrait")
        redirect_to(@certinspection)
      else
        send_data data, type: "application/pdf", disposition: "inline",
                  filename: "Receipt_#{@certinspection.Permit}.pdf"
      end
   end

    def certificate
    @certinspection = Certinspection.find(params[:id])
    @tmpfile = File.join(Dir.tmpdir, "File#{@certinspection.id}_CertofinspectionABC.pdf")
    filled_certificate(@certinspection, certtype: params[:certtype]).write(@tmpfile)

    if params[:view] != "PDF"
      print_files(cardprinter, cardbin, @tmpfile, "landscape")
      redirect_to(@certinspection)
    else
      send_file(@tmpfile, type: "application/pdf", disposition: "inline", x_sendfile: true)
    end
  end

  private

  def certificate_template_name(ci, certtype: nil)
    type = certtype.presence || (
      if ci.LiqEntLicense.to_s.upcase == "YES"
        "ABC"
      elsif ci.Temp_Conditions.present?
        "TEMP"
      else
        "CI"
      end
    )
    case type.to_s.upcase
    when "ABC" then "CertofinspectionABC.pdf"
    when "TEMP" then "Temporary_CI.pdf"
    else "Certofinspection.pdf"
    end
  end

  def certificate_form_fields(ci)
    fields = {}
    Certinspection.content_columns.each do |column|
      fields[pdf_field_name(column.name)] = ci.send(column.name)
    end
    fields
  end

  def filled_certificate(ci, certtype: nil)
    PdfFormFiller.fill(
      Rails.root.join("public", certificate_template_name(ci, certtype: certtype)),
      certificate_form_fields(ci)
    )
  end

  def merged_certificate_pdf(records)
    merged = HexaPDF::Document.new
    records.each do |ci|
      filled_certificate(ci).doc.pages.each do |page|
        merged.pages << merged.import(page)
      end
    end
    io = StringIO.new
    merged.write(io)
    io.string
  end

  def certinspection_params
    params.require(:certinspection).permit(
      :Permit, :Parcel, :Date_Issued, :Date_Expires, :Inspection_Date, :Fee,
      :Street_Number, :Street_Name, :Unit, :City, :State, :Zip, :Owner, :Premises,
      :Description, :LiqEntLicense, :Placeofassembly, :Total_Load,
      :Notify_Month, :Notify_Year, :Temp_Conditions,
      :STORY1, :STORY2, :STORY3, :STORY4, :STORY5, :STORY6,
      :STORY7, :STORY8, :STORY9, :STORY10, :STORY11, :STORY12
    )
  end
end

