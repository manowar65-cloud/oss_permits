class CofosController < ApplicationController
  include Pagy::Backend
  helper_method :receipt, :permit, :cost, :sort_column, :sort_direction
  before_action :authorize_cofo_access, only: [:show, :edit, :update, :destroy]

  def sort_direction
    %w[asc desc].include?(params[:direction]) ? params[:direction] : "asc"
  end

  def sort_column
    Cofo.column_names.include?(params[:sort]) ? params[:sort] : "Entry_Date"
  end

  def authorize_cofo_access
    @cofo = Cofo.find(params[:id])
    authorize! :read, @cofo
  end

  def show
    @cofo = Cofo.find(params[:id])
    @cotypes = Cotype.all
    @building_permit = Building.find_by(Permit: @cofo.Permit)
  end

  def index
    @permit_type = "Certificate of Occupancy"
    query = if params[:Map_Lot]
              Cofo.where(Parcel: params[:Map_Lot])
            elsif params[:expired].present?
              Cofo.where("Date_Expires < ? AND (Final IS NULL OR Final = 0)", Date.current).order(Date_Expires: :asc)
            elsif params[:search]
              Cofo.search(
                params[:from], params[:to], params[:view], params[:search_by],
                params[:search], params[:search_by2], params[:search2], params[:search3],
                params[:page], "#{sort_column} #{sort_direction}", params[:sort_2]
              )
            else
              Cofo.all
            end
    @model = query # For Search
    if search_pdf_request?
      records = query.limit(500).to_a
      send_search_pdf(
        "Certificates of Occupancy",
        ["Permit", "CO Number", "Type", "Entry Date", "Fee"],
        records.map { |cofo| [cofo.Permit, cofo.CONumber, cofo.Type, cofo.Entry_Date, cofo.Fee] },
        filename: "cofos-#{Date.today}.pdf"
      )
      return
    end

    @pagy, @cofos = pagy(query, items: 20)

    respond_to do |format|
      format.html
      format.xml { render xml: @cofos }
       format.pdf do
        send_search_pdf(
          "Certificates of Occupancy",
          ["Permit", "CO Number", "Type", "Entry Date", "Fee"],
          @cofos.map { |cofo| [cofo.Permit, cofo.CONumber, cofo.Type, cofo.Entry_Date, cofo.Fee] },
          filename: "cofos-#{Date.today}.pdf"
        )
       end
      format.csv do
        cols = "Parcel, Permit, CONumber, Type, Stipulations, Entry_Date, Date_Expires, Fee, Check_Number, Payment_Date, Final"
        csv_data = convert_to_csv(@cofos, cols, "Certificate of Occupancy")
        send_data csv_data, type: "text/csv", filename: "cofos.csv", disposition: "attachment"
      end
    end
  end

  def new
    @permit_type = "Certificate of Occupancy"
    @setting = Appsetting.first
    @cotypes = Cotype.order(:CoType)
    @building_permit = Building.find(params[:building_id])
    @cofo = Cofo.new
    @electric_not_final = Electric.where(Building_Permit_Number: @building_permit.Permit, Final_Co: false).load
    @plumbing_not_final = Plumbing.where(Building_Permit_Number: @building_permit.Permit, Final_Co: false).load
    @electric_permits = Electric.where(Building_Permit_Number: @building_permit.Permit).load
    @plumbing_permits = Plumbing.where(Building_Permit_Number: @building_permit.Permit).load

    e_message = ""
    p_message = ""
    no_co = 0
    @electric_permits.each do |e|
      if e.Temp_Co == false && e.Final_Co == false
        e_message += " Electrical Permit #{e.Permit}"
        no_co += 1
      end
    end
    @plumbing_permits.each do |p|
      if p.Temp_Co == false && p.Final_Co == false
        p_message += " #{p.PermitType} Permit #{p.Permit}"
        no_co += 1
      end
    end
    b_message = " Building Permit #{@building_permit.Permit}" unless @building_permit.Temp_Co

    if @building_permit.Temp_Co || (@building_permit.Final_Co && no_co < 1)
      respond_to do |format|
        format.html
        format.xml { render xml: @cofo }
      end
    else
      flash[:alert] = "You can't enter a CO because #{e_message}#{p_message}#{b_message} no Temp Final or Final Inspections."
      redirect_to permit_path(@building_permit, Permit_Type: 'Building', tab: 'cofo') and return
    end
  end

  def edit
    @permit_type = "Certificate of Occupancy"
    @setting = Appsetting.first
    @cotypes = Cotype.order(:CoType)
    @cofo = Cofo.find(params[:id])
    @building_permit = Building.find_by(Permit: @cofo.Permit)
    @electric_not_final = Electric.where(Building_Permit_Number: @building_permit.Permit, Final_Co: false).load
    @plumbing_not_final = Plumbing.where(Building_Permit_Number: @building_permit.Permit, Final_Co: false).load
  end

  def create
    @permit_type = "Certificate of Occupancy"
    @setting = Appsetting.first
    @cotypes = Cotype.order(:CoType)
    @cofo = Cofo.new(cofo_params)
    @permitnumber = Permitnumber.find(1)
    @cofo.CONumber = "CO#{@permitnumber.conumber + 1}"
    @building_permit = Building.find_by(Permit: @cofo.Permit)
    if @building_permit
      @electric_not_final = Electric.where(Building_Permit_Number: @building_permit.Permit, Final_Co: false).load
      @plumbing_not_final = Plumbing.where(Building_Permit_Number: @building_permit.Permit, Final_Co: false).load
    else
      @electric_not_final = []
      @plumbing_not_final = []
    end
    @opencofos = Cofo.where(Permit: @cofo.Permit)

    respond_to do |format|
      if @cofo.save
        @permitnumber.increment!(:conumber)
        if @cofo.Final?
          @opencofos.each { |co| co.update(Final: true) }
        end
        flash[:notice] = 'CO was successfully created.'
        format.html { redirect_to @cofo }
        format.xml { render xml: @cofo, status: :created, location: @cofo }
      else
        format.html { render :new, status: :unprocessable_content }
        format.xml { render xml: @cofo.errors, status: :unprocessable_content }
      end
    end
  end

  def update
    @permit_type = "Certificate of Occupancy"
    @setting = Appsetting.first
    @cotypes = Cotype.order(:CoType)
    @cofo = Cofo.find(params[:id])
    @opencofos = Cofo.where(Permit: @cofo.Permit)

    respond_to do |format|
      if @cofo.update(cofo_params)
        if @cofo.Final?
          @opencofos.each { |co| co.update(Final: true) }
        else
          @opencofos.each { |co| co.update(Final: false) }
        end
        flash[:notice] = 'CO was successfully updated.'
        format.html { redirect_to @cofo }
        format.xml { head :ok }
      else
        format.html { render :edit, status: :unprocessable_content }
        format.xml { render xml: @cofo.errors, status: :unprocessable_content }
      end
    end
  end

  def destroy
    @cofo = Cofo.find(params[:id])
    @cofo.destroy
    respond_to do |format|
      format.html { redirect_to buildings_url }
      format.xml { head :ok }
    end
  end

def receipt
  @cofo = Cofo.find(params[:id])
  @building = Building.where("Permit = ?", @cofo.Permit).first
  extra = { "CO number" => @cofo.CONumber }
  if @building
    extra["Owner"] = @building.Owner
    extra["Location"] = "#{@building.Street_Number} #{@building.Street_Name}".strip
    extra["Parcel"] = @building.Parcel
  end
  data = OfficePdf.record_receipt(title: "Certificate of Occupancy Receipt", record: @cofo, extra: extra)

  if params[:view] != "PDF"
    @tmpfile = File.join(Dir::tmpdir, "File#{@cofo.id}_Receipt.pdf")
    File.binwrite(@tmpfile, data)
    print_files(cardprinter, cardbin, @tmpfile, 'portrait')
    redirect_to @cofo
  else
    send_data data, type: "application/pdf", disposition: "inline",
              filename: "Receipt_#{@cofo.CONumber}.pdf"
  end
end
  
def certificate
  @cofo = Cofo.find(params[:id])
  @building = Building.find_by(Permit: @cofo.Permit)
  @appsettings = Appsetting.find(1)
  Rails.logger.debug "Entry_Date: class=#{@cofo.Entry_Date.class.name}, value: #{@cofo.Entry_Date.inspect}"
  doc = HexaPDF::Document.open(Rails.root.join("public", "CofO2.pdf").to_s)
  form = doc.acro_form
  if form
    form.field_by_name('CityName').field_value = @appsettings.CityName if form.field_by_name('CityName') 
    form.field_by_name('Permit').field_value = @cofo.Permit if form.field_by_name('Permit')
    form.field_by_name('Type').field_value = @cofo.Type if form.field_by_name('Type')
    form.field_by_name('CONumber').field_value = @cofo.CONumber if form.field_by_name('CONumber')
    form.field_by_name('EntryDate').field_value = @cofo.Entry_Date&.to_fs(:EntryDate) || "N/A" if form.field_by_name('EntryDate')
    form.field_by_name('DateExpires').field_value = @cofo.Date_Expires&.to_fs(:EntryDate) || "N/A" if form.field_by_name('DateExpires')
    form.field_by_name('Stipulations').field_value = @cofo.Stipulations if form.field_by_name('Stipulations')
    form.field_by_name('Fee').field_value = number_to_currency(@cofo.Fee) if form.field_by_name('Fee')
    form.field_by_name('Payment_Date').field_value = @cofo.Payment_Date&.to_fs(:EntryDate) || "N/A" if form.field_by_name('Payment_Date')
    form.field_by_name('Check_Number').field_value = @cofo.Check_Number || "N/A" if form.field_by_name('Check_Number')
    form.field_by_name('Final').field_value = @cofo.Final? ? "Yes" : "No" if form.field_by_name('Final')
    form.field_by_name('Temp').field_value = @cofo.Temp? ? "Yes" : "No" if form.field_by_name('Temp')
    form.field_by_name('Parcel').field_value = @cofo.Parcel if form.field_by_name('Parcel')
    form.field_by_name('Fee').field_value = @cofo.Fee.to_s if form.field_by_name('Fee')
    # Building fields
    form.field_by_name('Permit').field_value = @building.Permit if form.field_by_name('Permit') && @building
    form.field_by_name('Owner').field_value = @building.Owner if form.field_by_name('Owner') && @building
    form.field_by_name('Street_Number').field_value = @building.Street_Number if form.field_by_name('Street_Number') && @building
    form.field_by_name('Street').field_value = @building.Street_Name if form.field_by_name('Street') && @building
    form.field_by_name('Parcel').field_value = @building.Parcel if form.field_by_name('Parcel') && @building
  else
    Rails.logger.error("No AcroForm found in CofO.pdf")
  end

  # Add the logo image
  # Adjust x, y, width, height based on your PDF template's layout (coordinates in points: 1 inch = 72 points)
  # For example, place the logo at the top-left
  image_path = Rails.root.join('app', 'assets', 'images', 'logo.png').to_s
  image = doc.images.add(image_path)
  canvas = doc.pages[0].canvas(type: :overlay)  # Overlay to add on top of existing content
  canvas.xobject(image, at: [100, 450], width: 100, height: 100)  # Adjust as needed

  # Flatten the form to make fields static (optional, but recommended for consistency with receipt)
  if form
    unflattened_fields = form.flatten
    # Optional: Rails.logger.warn("Unflattened fields: #{unflattened_fields.inspect}") if unflattened_fields.any?
  end

  @tmpfile = Rails.root.join("tmp", "File#{@cofo.id}_CofO.pdf")
  doc.write @tmpfile.to_s

  if params[:view] != "PDF"
    print_files(cardprinter, cardbin, @tmpfile.to_s, 'landscape')
    redirect_to @cofo
  else
    send_data File.binread(@tmpfile), type: "application/pdf", disposition: "inline"
  end
end

  private

  def cofo_params
    params.require(:cofo).permit(
      :Permit, :Stipulations, :Date_Expires, :Entry_Date,
      :Fee, :Temp, :Final, :Type, :CONumber, :Payment_Date, :Check_Number, :Parcel
    )
  end
end