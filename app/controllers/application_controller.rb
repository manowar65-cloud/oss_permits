class ApplicationController < ActionController::Base
  include Pagy::Backend
  include ActionView::Helpers::NumberHelper

  protect_from_forgery with: :exception
  rescue_from CanCan::AccessDenied do |_exception|
    redirect_to root_path, alert: "You don't have permission to do that."
  end
  before_action :configure_permitted_parameters, if: :devise_controller?
  before_action :prepare_for_mobile
  before_action :authenticate_any!, if: -> { !devise_controller? }
  before_action :debug_warden_state, if: -> { !devise_controller? }

  # Use sessions layout for Devise controllers
  layout :devise_layout

  def devise_layout
    devise_controller? ? 'sessions' : 'application'
  end

  def debug_warden_state
    Rails.logger.debug "[WARDEN] user: #{warden.user(:user)&.id.inspect} | contractor: #{warden.user(:contractor)&.id.inspect} | contractors: #{warden.user(:contractors)&.id.inspect}"
  end 
   helper_method :current_contractor, :contractor_signed_in?, :mobile_device?,
                 :city_town, :checkyear, :newpermit, :utilemail,
                 :cardprinter, :cardbin, :receiptprinter, :receiptbin,
                 :defaultprinter, :defaultbin, :print_files, :get_license,
                 :convert_to_csv, :export, :number_to_currency, :sanitize_filename,
                 :contractor_owns_record?

  Time::DATE_FORMATS[:AppDate] = "%a, %b %d, %Y at %I:%M %p"
  Time::DATE_FORMATS[:EntryDate] = "%b %d, %Y"
  Time::DATE_FORMATS[:Calendar] = "%Y-%m-%dT%H:%M:%S"
  Time::DATE_FORMATS[:Inspection_time] = "%I:%M %p"
  Time::DATE_FORMATS[:Inspection] = "%Y-%m-%d"
  Time::DATE_FORMATS[:Today] = ->(time) { time.strftime("%A, %b %e %Y") }
  Time::DATE_FORMATS[:pretty] = ->(time) { time.strftime("%A, %b %e at %I:%M%p").downcase }

  private

  # Official PDF forms still name the site-street field Street.
  def pdf_field_name(column_name)
    column_name == "Street_Name" ? "Street" : column_name
  end

  # Combined authentication
def authenticate_any!
  # Controllers that allow either user or contractor auth
  Rails.logger.debug "[AUTH] #{request.fullpath} | controller: #{controller_name} | user_signed_in?: #{user_signed_in?} | contractor_signed_in?: #{contractor_signed_in?}"
  shared_controllers = %w[permits documents attachments certinspections cofos payments]
  contractor_lookup = controller_name == "contractors" && action_name == "lookup"

  if shared_controllers.include?(controller_name) || contractor_lookup
    unless user_signed_in? || contractor_signed_in?
      user = warden.authenticate(scope: :user)
      if user.nil?
        contractor = warden.authenticate(scope: :contractor)
        if contractor.nil?
          redirect_to new_contractor_session_path, alert: "You need to sign in first."
          return
        end
      end
    end
  elsif contractor_context?
    authenticate_contractor!
  else
    authenticate_user!
  end
end

  def contractor_context?
    controller_path.start_with?('contractors/') ||
      controller_name == 'contractor_dashboard' ||
      controller_name == 'contractor_accounts' ||
      controller_name == 'attachments' ||
      controller_name == 'certinspections' ||
      controller_name == 'cofos'
  end

  # Safely get current contractor
  def current_contractor
    @current_contractor ||= warden.authenticate(scope: :contractor)
  end

  def contractor_signed_in?
    !!current_contractor
  end

  def authenticate_user_or_contractor!
    unless user_signed_in? || contractor_signed_in?
      redirect_to new_user_session_path, alert: "You need to sign in first."
    end
  end

  def current_ability
    @current_ability ||= Ability.new(current_user, current_contractor)
  end

  def contractor_controller?
    controller_path.start_with?('contractors')
  end

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [:name, :title, :email, :password, :password_confirmation, :remember_me])
    devise_parameter_sanitizer.permit(:account_update, keys: [:name, :title, :email, :password, :password_confirmation, :current_password, :remember_me])

    if resource_class == Contractor
      devise_parameter_sanitizer.permit(:sign_up, keys: [:email, :password, :password_confirmation])
      devise_parameter_sanitizer.permit(:account_update, keys: [:email, :password, :password_confirmation, :current_password])
    end
  end

  def mobile_device?
    result = session[:mobile_param] == "1" || (request.user_agent&.match?(/Mobile|webOS|Android|iPhone|iPad|iPod|BlackBerry|IEMobile|Opera Mini/i))
    Rails.logger.debug "Mobile device detection: #{result}, User-Agent: #{request.user_agent}"
    result
  end

  def prepare_for_mobile
    session[:mobile_param] = params[:mobile] if params[:mobile]
    # Don't set mobile format for Devise controllers to avoid missing template errors
    request.format = :mobile if mobile_device? && !controller_path.start_with?('devise')
    Rails.logger.debug "Request format set to: #{request.format}, Mobile device: #{mobile_device?}"
  end

  def get_license(type, number)
    return unless type && number
    Contractor.find_for_permit_lookup(number, type)
  end
   
  def city_town
    @city_town ||= Appsetting.first&.CityName
  end

  def cardprinter
    @cardprinter ||= Appsetting.first&.CardPrinter
  end

  def cardbin
    @cardbin ||= Appsetting.first&.CardBin
  end

  def receiptprinter
    @receiptprinter ||= Appsetting.first&.ReceiptPrinter
  end

  def receiptbin
    @receiptbin ||= Appsetting.first&.ReceiptBin
  end

  def defaultprinter
    @defaultprinter ||= Appsetting.first&.DefaultPrinter
  end

  def defaultbin
    @defaultbin ||= Appsetting.first&.DefaultBin
  end

  def utilemail
    @utilemail ||= Appsetting.first&.Util_Email
  end

  def checkyear
    year = Date.today.strftime("%y")
    permitnumber = Permitnumber.first
    return unless permitnumber && year != permitnumber.year
    permitnumber.update(
      electricnumber: 1,
      buildingnumber: 1,
      plumbingnumber: 1,
      gasnumber: 1,
      cinumber: 1,
      conumber: 1,
      utilnumber: 1,
      ticketnumber: 1,
      appnumber: 1,
      year: year
    )
  end

  def newpermit(type)
    permitnumber = Permitnumber.first
    return unless permitnumber
    year = permitnumber.year
    number = case type
              when "electric" then permitnumber.electricnumber
              when "building" then permitnumber.buildingnumber
              when "plumbing" then permitnumber.plumbingnumber
              when "gas" then permitnumber.gasnumber
              when "ci" then permitnumber.cinumber
              when "co" then permitnumber.conumber
              when "utility" then permitnumber.utilnumber
              when "ticket" then permitnumber.ticketnumber
              when "app" then permitnumber.appnumber
              else nil
              end
    zeros = case number
             when 1000.. then ""
             when 100..999 then "0"
             when 10..99 then "00"
             else "000"
             end
    "#{year}#{zeros}#{number}"
  end

  def render_to_pdf(options = nil)
    data = render_to_string(options)
    pdf = Prawn::Document.new
    pdf.text data # Basic text rendering; parse HTML if needed for complex layouts
    pdf.render
  end

  def print_receipt(permit, contractor, type)
    applicant = if contractor&.Firm? || contractor&.Name?
                  "#{contractor.Name} #{contractor.Firm}"
                else
                  permit.Owner
                end
    address = if contractor&.Address?
                "#{contractor.Address} #{contractor.City} #{contractor.Zip}"
              else
                "#{permit.Street_Number} #{permit.Street_Name}"
              end
    send_data OfficePdf.record_receipt(
      title: type,
      record: permit,
      extra: { "Applicant" => applicant, "Mailing address" => address }
    ), type: "application/pdf", disposition: "inline"
  end

  def print_files(printer, bin, file, orientation)
    # Client-side printing: send PDF and trigger print dialog
    pdf_data = File.binread(file)
    base64_pdf = Base64.strict_encode64(pdf_data)
    render inline: <<~HTML
      <embed src="data:application/pdf;base64,#{base64_pdf}" type="application/pdf" width="100%" height="100%" />
      <script>window.print();</script>
HTML
  end

  def search_pdf_request?
    params[:view].to_s == "PDF" || request.format.pdf?
  end

  def send_search_pdf(title, headers, rows, filename:)
    if request.format.pdf?
      send_data SearchPdf.render(title: title, headers: headers, rows: rows),
                filename: filename,
                type: "application/pdf",
                disposition: "inline"
      return
    end

    @search_pdf_title = title
    @search_pdf_src = search_pdf_file_path
    @search_pdf_back_path = search_pdf_back_path
    render template: "shared/search_pdf"
  end

  def search_pdf_file_path
    path, query = request.fullpath.split("?", 2)
    path = path.sub(/\.pdf\z/, "") + ".pdf"
    query.present? ? "#{path}?#{query}" : path
  end

  def search_pdf_back_path
    path, query = request.fullpath.split("?", 2)
    path = path.sub(/\.pdf\z/, "")
    q = Rack::Utils.parse_nested_query(query.to_s)
    q["view"] = "Screen"
    q.empty? ? path : "#{path}?#{q.to_query}"
  end

  def export(data, name)
    @outfile = "#{name}_#{Time.now.strftime("%m-%d-%Y")}.csv"

    send_data data,
      type: 'text/csv; charset=iso-8859-1; header=present',
      disposition: "attachment",
      filename: @outfile

    flash[:notice] = "Export complete!"
  end  
  
  def convert_to_csv(rows, col_names, type)
    require 'csv'
    col_names = col_names.split(",").map(&:strip) if col_names.is_a?(String)

    CSV.generate do |csv|
      csv << ['', '', '', type] # Visibility gap
      csv << col_names # Header row
      rows.each do |row|
        csv << col_names.map do |name|
          # Handle method names that might have spaces or special characters
          method_name = name.strip.underscore
          if row.respond_to?(method_name)
            row.send(method_name)
          else
            # Fallback: try the original name
            row.send(name) rescue nil
          end
        end
      end
    end
  end

  private

  def sanitize_filename(filename)
    # Remove path traversal attempts and dangerous characters
    filename.to_s.gsub(/[\.\/:;|<>"*?\\]/, '_').gsub(/\s+/, '_').gsub(/[^0-9A-Za-z\-_]/, '')
  end

  def contractor_owns_record?(record)
    return false unless current_contractor && record

    license = current_contractor.LicenseNumber.to_s
    return false if license.blank?

    same_license = ->(value) { value.to_s == license || (value.to_s.match?(/\A\d+\z/) && license.match?(/\A\d+\z/) && value.to_i == license.to_i) }

    case record
    when Electric
      same_license.call(record.License_Number) || same_license.call(record.License_Number_Two)
    when Building
      same_license.call(record.Contractor_License)
    when Plumbing
      same_license.call(record.Plumber_License_Number)
    else
      false
    end
  end
end