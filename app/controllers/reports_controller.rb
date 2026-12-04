class ReportsController < ApplicationController
  include Pagy::Backend
  before_action :authenticate_user!
  before_action :require_payment_staff!, only: [:enter_payment, :enter_misc_receipt]

  ALLOWED_SEARCH_COLUMNS = ['Permit', 'Owner', 'Street_Number', 'Street_Name', 'Description', 'Parcel', 'Fee', 'ApptStart', 'EntryDate', 'Caller', 'Issue', 'Inspector']
  ALLOWED_SORT_COLUMNS = ['Entry_Date', 'Permit', 'Owner', 'Street_Number', 'Street_Name', 'Description', 'Parcel', 'Fee', 'ApptStart', 'EntryDate', 'Caller', 'Issue', 'Inspector']

  def index
    @mypermit = "Reports"
    @menu = [[""], [""], [""], [""], [""], ["current"]]

    respond_to do |format|
      format.html
    end
  end

  def search_by
    render layout: false
  end

  def sort
    render layout: false
  end

  def permit_fee
    case params[:permittype]
    when "1"
      @payment = Electric.find_by(Permit: params[:permit])
    when "2"
      @payment = Building.find_by(Permit: params[:permit])
    when "3"
      @payment = Plumbing.find_by(Permit: params[:permit])
    when "4"
      @payment = Cofo.find_by(CONumber: params[:permit])
    when "5"
      @payment = Certinspection.find_by(Permit: params[:permit])
    when "6"
      @payment = Miscreceipt.find_by(id: params[:permit])
    end

    render layout: false
  end

  def enter_misc_receipt
    issue_date = Date.new(params[:Entry_Date][:year].to_i, params[:Entry_Date][:month].to_i, params[:Entry_Date][:day].to_i)

    @receipt = Miscreceipt.create(Permit: 0)
    @receipt.update(
      Permit: @receipt.id,
      Name: params[:Name],
      Street_Name: params[:Street_Name],
      Check_Number: params[:Check_Number],
      Description: params[:Description],
      Street_Number: params[:Street_Number],
      Fee: params[:Fee],
      Entry_Date: issue_date,
      Payment_Date: issue_date
    )

    data = OfficePdf.record_receipt(
      title: "Miscellaneous Receipt",
      record: @receipt,
      extra: { "Contractor" => @receipt.Name }
    )
    tmpfile = Rails.root.join("tmp", "File#{@receipt.id}_Receipt.pdf")
    File.binwrite(tmpfile, data)

    print_files(receiptprinter, receiptbin, tmpfile, "portrait")
  rescue => exc
    Rails.logger.error("Message for the log file #{exc.message}")
    flash[:notice] = "Let's do that again: #{exc.message}"
    redirect_to reports_path
  end

  def export
    type = case params[:type]
           when "1" then "Electric"
           when "2" then "Building"
           when "3" then "Plumbing"
           when "4" then "CofO"
           when "5" then "Inspection"
           when "6" then "Miscreceipt"
           when "7" then "Parcels"
           when "8" then "Tickets"
           end

    to_date = Date.new(params[:to][:year].to_i, params[:to][:month].to_i, params[:to][:day].to_i)
    from_date = Date.new(params[:from][:year].to_i, params[:from][:month].to_i, params[:from][:day].to_i)

    search_by = ALLOWED_SEARCH_COLUMNS.include?(params[:search_by]) ? params[:search_by] : 'Permit'
    sort_by = ALLOWED_SORT_COLUMNS.include?(params[:sort]) ? params[:sort] : 'Entry_Date'
    search = params[:search]

    if params[:export] == "2"
      if params[:type] != "7" && params[:type] != "5" && params[:type] != "6"
        rows = type.constantize.where("#{search_by} LIKE ? AND Entry_Date BETWEEN ? AND ?", "%#{search}%", from_date, to_date)
                               .select("Entry_Date,Parcel,Permit,Owner,Street_Number,Street_Name,Description,Fee,Payment_Date,Check_Number")
                               .order(sort_by)
        csv_data = generate_csv(rows, "Entry_Date,Parcel,Permit,Owner,Street_Number,Street_Name,Description,Fee,Payment_Date,Check_Number", type)
      elsif params[:type] == "5"
        rows = type.constantize.where("#{search_by} LIKE ? AND ApptStart BETWEEN ? AND ?", "%#{search}%", from_date, to_date)
                               .select("ApptStart,Permit,ApptLocation,PermitDescription,InspectionType,Floor_Wing,Pass,Fail")
                               .order(sort_by)
        csv_data = generate_csv(rows, "ApptStart,Permit,ApptLocation,PermitDescription,InspectionType,Floor_Wing,Pass,Fail", "Misc Receipts")
      elsif params[:type] == "6"
        rows = type.constantize.where("#{search_by} LIKE ? AND EntryDate BETWEEN ? AND ?", "%#{search}%", from_date, to_date)
                               .select("EntryDate,Permit,Owner,Street_Number,Address,Description,Fee,paymentdate,checknumber")
                               .order(sort_by)
        csv_data = generate_csv(rows, "EntryDate,Permit,Owner,Street_Number,Address,Description,Fee,paymentdate,checknumber", "Misc Receipts")
      elsif params[:type] == "7"
        conditions = ["#{search_by} LIKE ? AND Entry_Date BETWEEN ? AND ?", "%#{search}%", from_date, to_date]
        cols = "Entry_Date,Parcel,Permit,Owner,Street_Number,Street_Name,Description,Fee,Payment_Date,Check_Number"
        csv_data = generate_csv(Electric.where(conditions).select(cols).order(sort_by), cols, "Electrical Permits")
        csv_data += generate_csv(Building.where(conditions).select(cols).order(sort_by), cols, "Building Permits")
        csv_data += generate_csv(Plumbing.where(conditions).select(cols).order(sort_by), cols, "Plumbing/Gas")
      elsif params[:type] == "8"
        rows = Ticket.where("#{search_by} LIKE ? AND Entry_Date BETWEEN ? AND ?", "%#{search}%", from_date, to_date)
                            .select("Entry_Date,Parcel,Caller,Issue,Street_Number,Street_Name,Description,Inspector,Closed")
                            .order(sort_by)
        csv_data = generate_csv(rows, "Entry_Date,Parcel,Caller,Issue,Street_Number,Street_Name,Description,Inspector,Closed", "Tickets")
      end

      send_data csv_data, type: "text/csv; charset=iso-8859-1; header=present", disposition: "attachment", filename: "#{@outfile}.csv"
    end

    if params[:export] == "1"
      headers = %w[Entry_Date Parcel Permit Owner Street_Number Street_Name Description Fee Payment_Date Check_Number]
      rows = type.constantize.where("#{search_by} LIKE ? AND Entry_Date BETWEEN ? AND ?", "%#{params[:search]}%", from_date, to_date)
                             .select(headers.join(","))
                             .order(sort_by)
                             .map { |r| headers.map { |h| r.send(h) } }
      send_data OfficePdf.report(
        title: "#{type} Report",
        subtitle: "#{from_date} through #{to_date}",
        headers: headers,
        rows: rows
      ), filename: "#{@outfile}.pdf", type: "application/pdf", disposition: "inline"
    end
  rescue => exc
    Rails.logger.error("Message for the log file #{exc.message}")
    flash[:notice] = "Let's do that again: #{exc.message}"
    redirect_to action: "index"
  end

  def enter_payment
    my_date = Date.new(params[:paymentdate][:year].to_i, params[:paymentdate][:month].to_i, params[:paymentdate][:day].to_i)

    case params[:permittype].to_i
    when 1
      @electric = Electric.find_by(Permit: params[:permit])
      @electric.update(Payment_Date: my_date, Check_Number: params[:check])
      # Trigger workflow transition if permit is in payment_required status
      if @electric.status == 8
        @electric.mark_paid!
        @electric.save!
      end
    when 2
      @building = Building.find_by(Permit: params[:permit])
      @building.update(Payment_Date: my_date, Check_Number: params[:check])
      # Trigger workflow transition if permit is in payment_required status
      if @building.status == 8
        @building.mark_paid!
        @building.save!
      end
    when 3
      @plumbing = Plumbing.find_by(Permit: params[:permit])
      @plumbing.update(Payment_Date: my_date, Check_Number: params[:check])
      # Trigger workflow transition if permit is in payment_required status
      if @plumbing.status == 8
        @plumbing.mark_paid!
        @plumbing.save!
      end
    when 4
      @cofo = Cofo.find_by(CONumber: params[:permit])
      @cofo.update(Payment_Date: my_date, Check_Number: params[:check])
    when 5
      @cofo = Certinspection.find_by(Permit: params[:permit])
      @cofo.update(Payment_Date: my_date, Check_Number: params[:check])
    when 6
      @misc = Miscreceipt.find_by(id: params[:permit])
      @misc.update(Payment_Date: my_date, Check_Number: params[:check])
    end

    redirect_to reports_path
  rescue => exc
    Rails.logger.error("Message for the log file #{exc.message}")
    flash[:notice] = "Let's do that again: #{exc.message}"
    redirect_to reports_path
  end

  def daily_receipts
    @receipt_from, @receipt_to = receipt_date_range
    all_rows = ReceiptReport.rows(from: @receipt_from, to: @receipt_to)
    @receipt_total = ReceiptReport.total(all_rows)
    @receipt_months = ReceiptReport.month_totals(all_rows)
    title = @receipt_from == @receipt_to ? "Receipts #{@receipt_from.strftime("%m/%d/%Y")}" : "Receipts #{@receipt_from.strftime("%m/%d/%Y")}–#{@receipt_to.strftime("%m/%d/%Y")}"

    case params[:view].to_s.upcase
    when "CSV"
      send_data ReceiptReport.csv(from: @receipt_from, to: @receipt_to),
                type: "text/csv; charset=utf-8; header=present",
                disposition: "attachment",
                filename: "receipts-#{@receipt_from}-#{@receipt_to}.csv"
    when "PDF"
      send_data OfficePdf.report(
        title: title,
        subtitle: "#{all_rows.size} payments",
        headers: ReceiptReport::HEADERS,
        rows: ReceiptReport.table(all_rows),
        summary_title: "Totals by month",
        summary_headers: %w[Month Payments Total],
        summary_rows: ReceiptReport.month_summary_rows(all_rows),
        align_right: [5],
        summary_align_right: [1, 2]
      ), type: "application/pdf", disposition: "attachment", filename: "receipts-#{@receipt_from}-#{@receipt_to}.pdf"
    else
      @pagy, @receipt_rows = paginate_receipt_rows(all_rows)
      @mypermit = "Reports"
      @menu = [[""], [""], [""], [""], [""], ["current"]]
      render :index
    end
  rescue => exc
    Rails.logger.error("Message for the log file #{exc.message}")
    flash[:notice] = "Let's do that again: #{exc.message}"
    redirect_to reports_path
  end

  def expired_co_report
    cols = "CONumber,Permit,Stipulations,Type,Entry_Date,Date_Expires,Temp"
    rows = Cofo.where("Date_Expires < CURRENT_DATE AND Final <> 1").select(cols).order("Date_Expires")
    csv_data = generate_csv(rows, cols, "Expired C of O Report")

    @outfile = "CofO_Expiration_Report_#{Time.now.strftime("%m-%d-%Y")}.csv"

    send_data csv_data, type: "text/csv; charset=iso-8859-1; header=present", disposition: "attachment", filename: @outfile
    flash[:notice] = "Export complete!"
  rescue => exc
    Rails.logger.error("Message for the log file #{exc.message}")
    flash[:notice] = "Let's do that again: #{exc.message}"
    redirect_to action: "index"
  end

  def due_ci_report
    return if render_ci_due_check

    rows = Certinspection.cycle_this_month.order("Street_Name, Street_Number, Permit")
    csv_data = CSV.generate do |csv|
      csv << ["", "", "", "Due CI Report"]
      csv << %w[Permit Owner Street_Number Street Description Notify_Month Status Created Paid Inspected Completed]
      rows.each do |ci|
        csv << [
          ci.Permit, ci.Owner, ci.Street_Number, ci.Street_Name, ci.Description, ci.Notify_Month,
          ci.cycle_status,
          ci.cycle_flag(ci.cycle_created?),
          ci.cycle_flag(ci.cycle_paid?),
          ci.cycle_flag(ci.cycle_inspected?),
          ci.cycle_flag(ci.cycle_completed?)
        ]
      end
    end

    @outfile = "Due_CI_Report_#{Time.now.strftime("%m-%d-%Y")}.csv"

    send_data csv_data, type: "text/csv; charset=iso-8859-1; header=present", disposition: "attachment", filename: @outfile
    flash[:notice] = "Export complete!"
  rescue => exc
    Rails.logger.error("Message for the log file #{exc.message}")
    flash[:notice] = "Let's do that again: #{exc.message}"
    redirect_to action: "index"
  end

  def generate_csv (rows, col_names, type)
    col_names = col_names.split(",") if col_names.is_a?(String)
    CSV.generate do |csv|
      csv << ["", "", "", type]
      csv << col_names
      rows.each { |row| csv << col_names.map { |name| row.send(name) } }
    end
  end

  def ci_letters
    send_ci_due_pdf(:letter, "CI_Due_Letters.pdf")
  end

  def ci_envelopes
    send_ci_due_pdf(:envelope, "CI_Due_Envelopes.pdf")
  end

  private

  def ci_due_this_month
    Certinspection.cycle_this_month
  end

  def send_ci_due_pdf(kind, filename)
    return if render_ci_due_check

    setting = Appsetting.first
    due = ci_due_this_month.to_a
    bytes = if kind == :letter
              CiDueMailing.letters_pdf(due, setting)
            else
              CiDueMailing.envelopes_pdf(due, setting)
            end
    send_data bytes, type: "application/pdf", disposition: "inline", filename: filename
  rescue => exc
    Rails.logger.error("Message for the log file #{exc.message}")
    flash[:notice] = "Let's do that again: #{exc.message}"
    redirect_back fallback_location: root_path
  end

  def render_ci_due_check
    due = ci_due_this_month.exists?
    if params[:check].present?
      render json: { due: due, message: "None due this month." }
      return true
    end
    unless due
      redirect_back fallback_location: root_path, notice: "None due this month."
      return true
    end
    false
  end

  def paginate_receipt_rows(rows, limit: 25)
    count = Array(rows).size
    last_page = [(count.to_f / limit).ceil, 1].max
    page = params[:page].to_i
    page = 1 if page < 1
    page = last_page if page > last_page
    pagy = Pagy.new(count: count, page: page, limit: limit)
    [pagy, Array(rows[pagy.offset, pagy.limit])]
  end

  def receipt_date_range
    if params[:from].is_a?(ActionController::Parameters) || params[:from].is_a?(Hash)
      from = receipt_part_date(params[:from])
      to = receipt_part_date(params[:to])
    elsif params[:paymentdate].is_a?(ActionController::Parameters) || params[:paymentdate].is_a?(Hash)
      from = to = receipt_part_date(params[:paymentdate])
    else
      from = to = Date.current
    end
    from, to = to, from if from > to
    [from, to]
  end

  def receipt_part_date(parts)
    year = receipt_year(parts[:year])
    month = parts[:month].to_i.clamp(1, 12)
    day = parts[:day].to_i.clamp(1, 31)
    Date.new(year, month, [day, Time.days_in_month(month, year)].min)
  rescue ArgumentError
    Date.current
  end

  def receipt_year(value)
    year = value.to_i
    year = 1980 if year < 1980
    year = Date.current.year if year.zero? || year > Date.current.year
    year
  end

  def require_payment_staff!
    unless current_user&.admin? || current_user&.has_role?("Manager") || current_user&.has_role?("Clerk")
      redirect_to reports_path, alert: "You don't have permission to record payments."
    end
  end
end