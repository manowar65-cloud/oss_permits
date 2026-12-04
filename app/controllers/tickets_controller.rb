class TicketsController < ApplicationController
  include Pagy::Backend
  before_action :authenticate_user!

  helper_method :sort_column, :sort_direction

  def sort_direction
    %w[asc desc].include?(params[:direction]) ? params[:direction] : "asc"
  end

  def sort_column
    Ticket.column_names.include?(params[:sort]) ? params[:sort] : "Entry_Date"
  end

  def index
    @permit_type = "Call Center"
    @menu = [[""], [""], ["current"], [""], [""]]
    inspector = current_user.name

    @permits = if params[:Map_Lot]
                 Ticket.where(Parcel: params[:Map_Lot])
               else
                 Ticket.search(params[:from], params[:to], params[:view], params[:search_by], params[:search],
                               params[:search_by2], params[:search2], params[:search3], params[:page],
                               "#{sort_column} #{sort_direction}", params[:sort_2])
               end

    @model = @permits # For Search
    if search_pdf_request?
      records = @permits.limit(500).to_a
      send_search_pdf(
        "Calls",
        ["Parcel", "Permit", "Street", "Caller", "Description", "Inspector"],
        records.map { |ticket|
          [ticket.Parcel, ticket.Permit, "#{ticket.Street_Number} #{ticket.Street_Name}".strip, ticket.Caller, ticket.Description, ticket.Inspector]
        },
        filename: "tickets-#{Date.today}.pdf"
      )
      return
    end

    @pagy, @tickets = pagy(@permits, items: 15)
    respond_to do |format|
      format.html
      format.xml { render xml: @tickets }
      format.pdf do
        send_search_pdf(
          "Calls",
          ["Parcel", "Permit", "Street", "Caller", "Description", "Inspector"],
          @tickets.map { |ticket|
            [ticket.Parcel, ticket.Permit, "#{ticket.Street_Number} #{ticket.Street_Name}".strip, ticket.Caller, ticket.Description, ticket.Inspector]
          },
          filename: "tickets-#{Date.today}.pdf"
        )
      end
      format.csv do
        cols = "Parcel,Permit,Street_Number,Street_Name,Description,Caller,Entry_Date,Department,Inspector,Final_Co"
        csv_data = convert_to_csv(@tickets, cols, "Permits in CSV Format")
        error = export(csv_data, "Permits in CSV Format")
        return unless error.nil? # Avoid double render
      end
    end
  end

  def user_list
    role = Role.find_by(Role: params[:ticket][:Department])
    @users = User.where(role_id: role.id).all
    render layout: false
  end

  def show
    @permit_type = "Call Center"
    @users = User.order(:Name)
    @departments = Department.order(:Department)
    @ticket = Ticket.find(params[:id])
    @inspections = @ticket.inspections.order(:ApptStart)
    @documents = @ticket.documents.order(:Due_Date)
    @issues = Issue.order(:Issue)
    @attachment = @ticket.attachments

    respond_to do |format|
      format.html
      format.xml { render xml: @ticket }
    end
  end

  def new
    @permit_type = "Ticket Center"
    @assessor = Assessor.find_by(ACCOUNT_NO: params[:Parcel]) if params[:Parcel]
    @users = User.order(:Name)
    @ticket = Ticket.new
    @departments = Department.order(:Department)
    @issues = Issue.order(:Issue)
    @ticket.Permit = newpermit("ticket")
    @setting = Appsetting.first

    respond_to do |format|
      format.html
      format.xml { render xml: @ticket }
    end
  end

  def edit
    @permit_type = "Call Center"
    @issues = Issue.order(:Issue)
    @users = User.order(:Name)
    @departments = Department.order(:Department)
    @ticket = Ticket.find(params[:id])
    @setting = Appsetting.first
  end

  def create
    @assessor = Assessor.find_by(ACCOUNT_NO: params[:Parcel]) if params[:Parcel]
    @issues = Issue.order(:Issue)
    @users = User.order(:Name)
    @departments = Department.order(:Department)
    @ticket = Ticket.new(ticket_params)
    @ticket.taken_by = current_user&.name if @ticket.taken_by.blank?
    @ticket.updated_by = current_user&.name if @ticket.updated_by.blank?
    authorize! :create, @ticket
    @permitnumber = Permitnumber.find(1)

    respond_to do |format|
      if @ticket.save
        @permitnumber.increment!(:ticketnumber)
        flash[:notice] = "Ticket was successfully created."
        format.html { redirect_to @ticket }
        format.xml { render xml: @ticket, status: :created, location: @ticket }
      else
        format.html { render :new, status: :unprocessable_content }
        format.xml { render xml: @ticket.errors, status: :unprocessable_content }
      end
    end
  end

  def update
    @users = User.order(:Name)
    @ticket = Ticket.find(params[:id])
    @ticket.updated_by = current_user.name

    if @ticket.Final_Co
      @ticket.documents.where(Permit_Type: "Ticket", Permit: @ticket.Permit).each do |doc|
        doc.update(Final: true)
      end
    end

    respond_to do |format|
      if @ticket.update(ticket_params)
        format.html { redirect_to @ticket, notice: "Ticket was successfully updated." }
        format.xml { head :ok }
      else
        format.html { render :edit, status: :unprocessable_content }
        format.xml { render xml: @ticket.errors, status: :unprocessable_content }
        format.pdf
      end
    end
  end

  def destroy
    @ticket = Ticket.find(params[:id])
    filename = sanitize_filename("#{@ticket.Map_Lot}-#{@ticket.id}-#{@ticket.DocType}.pdf")
    file = Rails.root.join("public/docs", filename)
    File.delete(file) if File.exist?(file)
    @ticket.destroy
    flash[:notice] = "Ticket deleted."

    respond_to do |format|
      format.html { redirect_to tickets_url }
      format.xml { head :ok }
    end
  end

  def print_envelope
    @ticket = Ticket.find(params[:id])
    template_path = Rails.root.join("public/envelope.pdf")
    pdf = Prawn::Document.new(template: template_path)
    # Note: Adjust coordinates [x, y] based on your template's field positions
    # y is from bottom; test and adjust
    pdf.text_box @ticket.Owner, at: [100, 700], width: 200, height: 20
    pdf.text_box @ticket.Owner_Address, at: [100, 680], width: 200, height: 20
    pdf.text_box @ticket.Owner_City, at: [100, 660], width: 200, height: 20
    pdf.text_box @ticket.Owner_State, at: [300, 660], width: 50, height: 20
    pdf.text_box @ticket.Owner_Zip, at: [360, 660], width: 100, height: 20

    tmpfilename = sanitize_filename("File#{@ticket.id}_envelope.pdf")
    tmpfile = Rails.root.join("tmp", tmpfilename)
    File.open(tmpfile, "wb") { |f| f.write(pdf.render) }

    send_file tmpfile, type: "application/pdf", disposition: "inline"
  end

  private

  def ticket_params
    params.require(:ticket).permit(
      :Parcel, :Permit, :Street_Number, :Street_Name, :Unit, :Description, :Caller, :Entry_Date,
      :Department, :Inspector, :Final_Co, :taken_by, :Issue, :Notes, :Date_of_Notice,
      :Due_Date, :Caller_Address, :Caller_City, :Caller_State, :Caller_Zip,
      :Caller_Email, :Caller_Phone
    )
  end
end
