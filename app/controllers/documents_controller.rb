class DocumentsController < ApplicationController
  skip_before_action :authenticate_user!,     raise: false
  skip_before_action :authenticate_contractor!, raise: false
  include Pagy::Backend

  helper_method :sort_column, :sort_direction

  def sort_direction
    %w[asc desc].include?(params[:direction]) ? params[:direction] : "asc"
  end

  def sort_column
    Document.column_names.include?(params[:sort]) ? params[:sort] : "Entry_Date"
  end

  def index
    @permit_type = "Document Center"
    @menu = [[""], [""], ["current"], [""], [""]]

    @docs = if params[:Map_Lot]
              Document.where(Parcel: params[:Map_Lot])
            else
              Document.search(params[:from], params[:to], params[:view], params[:search_by], params[:search],
                              params[:search_by2], params[:search2], params[:search3], params[:page],
                              "#{sort_column} #{sort_direction}", params[:sort_2])
            end

    @model = @docs # For Search
    if search_pdf_request?
      records = @docs.limit(500).to_a
      send_search_pdf(
        "Documents",
        ["Parcel", "Permit", "Street", "Owner", "Description", "Entry Date"],
        records.map { |doc|
          [doc.Parcel, doc.Permit, "#{doc.Street_Number} #{doc.Street_Name}".strip, doc.Owner, doc.Description, doc.Entry_Date]
        },
        filename: "documents-#{Date.today}.pdf"
      )
      return
    end

    @pagy, @documents = pagy(@docs, items: 20)

    respond_to do |format|
      format.html
      format.xml { render xml: @documents }
      format.pdf do
        send_search_pdf(
          "Documents",
          ["Parcel", "Permit", "Street", "Owner", "Description", "Entry Date"],
          @documents.map { |doc|
            [doc.Parcel, doc.Permit, "#{doc.Street_Number} #{doc.Street_Name}".strip, doc.Owner, doc.Description, doc.Entry_Date]
          },
          filename: "documents-#{Date.today}.pdf"
        )
      end
      format.csv do
        cols = "Parcel,Permit,Street_Number,Street_Name,Description,Owner,Entry_Date,Due_Date,Date_of_Notice,Inspector"
        csv_data = convert_to_csv(@documents, cols, "Permits in CSV Format")
        export(csv_data, "Permits in CSV Format")
        return # Avoid double render
      end
    end
  end

  def body
    @doctype = Doctype.find_by(Document: params[:document][:DocType])
    disabled = params[:edit] == 'true' ? 'disabled' : ''
    render html: "<textarea id='document_Body' name='document[Body]' cols='92' rows='26' #{disabled}>#{@doctype&.Body}</textarea>".html_safe
  end

  def show
    @permit_type = "Document Center"
    @document = Document.find(params[:id])
    @doctypes = Doctype.order(:Document)

    respond_to do |format|
      format.html
      format.xml { render xml: @document }
    end
  end

  def new
    @permit_type = "Document Center"
    
    if params[:Permit_Type] == "Building"
      @permit = Building.find_by(Permit: params[:Permit_No])
      @contractor = Contractor.find_for_permit_lookup(@permit.Contractor_License, "CS")
    end

    if params[:TicketPermit]
      @permit = Ticket.find_by(Permit: params[:TicketPermit])
      @assessor = Assessor.find_by(ACCOUNT_NO: @permit.Parcel)
    end

    if params[:Permit_Type] == "Electric"
      @permit = Electric.find_by(Permit: params[:Permit_No])
      license = @permit.License_Number || @permit.License_Number_Two
      licenseclass = @permit.License_Class || @permit.License_Class_Two
      @contractor = Contractor.find_by(LicenseNumber: license, LicenseClass: licenseclass)
    end

    if params[:Permit_Type] == "Plumbing" || params[:Permit_Type] == "Gas"
      @permit = Plumbing.find_by(Permit: params[:Permit_No])
      @contractor = Contractor.find_by(LicenseNumber: @permit.Plumber_License_Number, LicenseClass: @permit.Plumber_License_Type)
    end

    @assessor = Assessor.find_by(ACCOUNT_NO: @permit.Parcel) if @permit
    @assessor = Assessor.find_by(ACCOUNT_NO: params[:Parcel]) if params[:Parcel]

    @doctypes = Doctype.order(:Document)
    @document = Document.new
    @setting = Appsetting.first

    respond_to do |format|
      format.html
      format.xml { render xml: @document }
    end
  end

  def edit
    @permit_type = "Document Center"
    @document = Document.find(params[:id])
    @setting = Appsetting.first
    @doctypes = Doctype.order(:Document)
  end

  def create
    if params[:BldPermit]
      @permit = Building.find_by(Permit: params[:BldPermit])
    elsif params[:ElectPermit]
      @permit = Electric.find_by(Permit: params[:ElectPermit])
    elsif params[:PlumbPermit]
      @permit = Plumbing.find_by(Permit: params[:PlumbPermit])
    end

    @assessor = Assessor.find_by(ACCOUNT_NO: @permit.Parcel) if @permit
    @assessor = Assessor.find_by(ACCOUNT_NO: params[:Parcel]) if params[:Parcel]

    @doctypes = Doctype.order(:Document)
    @document = Document.new(document_params)
    authorize! :create, @document

    respond_to do |format|
      if @document.save
        format.html { redirect_to @document }
        format.xml { render xml: @document, status: :created, location: @document }
      else
        format.html { render :new, status: :unprocessable_content }
        format.xml { render xml: @document.errors, status: :unprocessable_content }
      end
    end
  end

  def update
    @document = Document.find(params[:id])
    @doctypes = Doctype.order(:Document)
    @document.updated_by = current_user.name

    respond_to do |format|
      if @document.update(document_params)
        format.html { redirect_to @document }
        format.xml { head :ok }
      else
        format.html { render :edit, status: :unprocessable_content }
        format.xml { render xml: @document.errors, status: :unprocessable_content }
        format.pdf
      end
    end
  end

  def destroy
    @document = Document.find(params[:id])
    authorize! :destroy, @document
    if @document.Document_Location.present?
      safe_path = safe_document_path(@document.Document_Location)
      File.delete(safe_path) if safe_path && File.exist?(safe_path)
    end
    @document.destroy

    respond_to do |format|
      format.html { redirect_to documents_url }
      format.xml { head :ok }
    end
  end

  def print_document
    @document = Document.find(params[:id])
    unless @document.Parcel.present? && @document.DocType.present?
      render plain: "Couldn't create document. Missing data perhaps?", status: :unprocessable_content
      return
    end

    @assessor = Assessor.find_by(ACCOUNT_NO: @document.Parcel)
    @user = User.find_by(name: @document.Inspector)

    send_to = [
      @document.Owner,
      @document.Owner_Address,
      [@document.Owner_City, @document.Owner_State, @document.Owner_Zip].compact_blank.join(" ")
    ].compact_blank
    meta = {}
    if @document.Permit_Type.present? || @document.Permit.present?
      meta["Permit"] = "#{@document.Permit_Type} Permit # #{@document.Permit}"
    end
    meta["Inspector"] = @user&.name || @document.Inspector
    meta["Due"] = "Please take care by: #{@document.Due_Date}" if @document.Due_Date
    data = OfficePdf.document_notice(
      title: @document.DocType.presence || "Notice",
      send_to: send_to,
      lines: [],
      body: @document.Body.to_s,
      meta: meta
    )

    dir = Rails.root.join("public/docs/documents")
    FileUtils.mkdir_p(dir)
    stem = sanitize_filename("#{@document.Parcel.to_s.squeeze(" ").strip}-#{@document.id}-#{@document.DocType}")
    file = dir.join("#{stem}.pdf")
    File.binwrite(file, data)
    @document.update(Document_Location: file.basename.to_s)
    render_pdf_embed(data)
  end

  def view_doc
    @document = Document.find(params[:id])
    authorize! :read, @document
    file = safe_document_path(@document.Document_Location)
    unless file && File.exist?(file)
      head :not_found and return
    end
    ext = File.extname(file).downcase.delete_prefix(".")
    send_file file, type: "application/#{ext.presence || 'octet-stream'}", disposition: "inline"
  end

  def print_envelope
    @document = Document.find(params[:id])
    setting = Appsetting.first
    data = OfficePdf.envelope do |doc|
      pdf = doc.pdf
      pdf.fill_color OfficePdf::NAVY
      pdf.text setting&.CityName.to_s, size: 10, style: :bold
      pdf.fill_color OfficePdf::SLATE
      pdf.text setting&.address.to_s, size: 9
      pdf.fill_color "000000"
      pdf.bounding_box([216, 360], width: 300, height: 120) do
        pdf.text @document.Owner.to_s, size: 12, style: :bold
        pdf.text @document.Owner_Address.to_s, size: 12
        pdf.text "#{@document.Owner_City}, #{@document.Owner_State} #{@document.Owner_Zip}", size: 12
      end
    end
    render_pdf_embed(data)
  end

  private

  def render_pdf_embed(pdf_data)
    src = ["data:", "application/pdf", ";base64,", Base64.strict_encode64(pdf_data)].join
    html = %(<embed src="#{src}" type="application/pdf" width="100%" height="100%" /><script>window.print();</script>)
    render html: html.html_safe
  end

  def document_params
    params.require(:document).permit(:Parcel, :Unit, :Body, :Permit, :Final, :Street_Number, :Street_Name, :Description, :Owner, :Entry_Date,
                                     :Due_Date, :Date_of_Notice, :Inspector, :DocType, :Permit_Type, :Owner_Address,
                                     :Owner_City, :Owner_State, :Owner_Zip)
  end

  def safe_document_path(location)
    return if location.blank?

    root = Rails.root.join("uploads", "documents").realpath
    candidate = Rails.root.join("uploads", "documents", File.basename(location.to_s))
    return unless candidate.exist?

    real = candidate.realpath
    real.to_s.start_with?(root.to_s) ? real : nil
  rescue Errno::ENOENT
    nil
  end
end