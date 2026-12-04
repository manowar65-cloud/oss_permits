class PaymentsController < ApplicationController
  PERMITTED_PAYMENTABLE_TYPES = %w[Building Electric Plumbing Ticket Inspection Cofo Certinspection].freeze

  skip_before_action :authenticate_any!, only: [:webhook], raise: false
  skip_before_action :authenticate_user!, only: [:webhook], raise: false
  skip_forgery_protection only: [:webhook]
  before_action :authenticate_user!, only: [:index, :lookup, :record_payment]
  load_and_authorize_resource except: [:lookup, :record_payment, :webhook, :new, :create, :confirm_mock, :show, :receipt]

  def index
    @payments = Payment.recent
    @payments = @payments.for_record(params[:permit_type], params[:permit_id]) if params[:permit_type].present?
  end

  def show
    @payment = Payment.find(params[:id])
    authorize_payment_access!(@payment)
    return if performed?

    sync_stripe_return
  end

  def new
    @permit = find_permit
    if @permit.nil?
      redirect_to root_path, alert: 'Permit not found'
      return
    end

    unless can_pay_online?(@permit)
      redirect_to permit_path(@permit, Permit_Type: params[:paymentable_type]),
                  alert: 'You cannot pay this permit online.'
      return
    end

    @payment = build_online_payment(@permit)
    authorize! :create, @payment

    start_stripe_checkout
    if @payment.persisted? && @payment.reload.completed?
      redirect_to payment_path(@payment), notice: "This payment is already completed."
    end
  end

  def create
    @permit = find_permit
    if @permit.nil?
      redirect_to root_path, alert: 'Permit not found'
      return
    end

    unless can_pay_online?(@permit)
      redirect_to permit_path(@permit, Permit_Type: params[:paymentable_type] || payment_params[:paymentable_type]),
                  alert: 'You cannot pay this permit online.'
      return
    end

    @payment = build_online_payment(@permit)
    authorize! :create, @payment

    if @payment.save
      start_stripe_checkout
      if @stripe_intent
        redirect_to new_payment_path(paymentable_type: @payment.paymentable_type, paymentable_id: @payment.paymentable_id),
                    notice: 'Payment initiated. Complete the card form to finish.'
      else
        render :new
      end
    else
      render :new
    end
  end

  def confirm_mock
    unless StripePaymentService.mock?
      redirect_to root_path, alert: "Test payments are only available when stripe-mock is enabled (STRIPE_MOCK_URL)."
      return
    end

    @payment = Payment.find(params[:id])
    authorize! :create, @payment

    service = StripePaymentService.new(@payment)
    intent = service.confirm_test_payment
    if intent&.status == "succeeded"
      redirect_to payment_path(@payment), notice: "Test payment completed (stripe-mock). Nothing was charged."
    else
      redirect_to new_payment_path(paymentable_type: @payment.paymentable_type, paymentable_id: @payment.paymentable_id),
                  alert: @payment.failure_reason.presence || "Test payment failed."
    end
  end

  def receipt
    @payment = Payment.find(params[:id])
    authorize_payment_access!(@payment)
    return if performed?

    unless @payment.completed?
      redirect_to payment_path(@payment), alert: "No receipt until this payment is completed."
      return
    end

    respond_to do |format|
      format.html
      format.pdf do
        send_data payment_receipt_pdf(@payment),
                  filename: "receipt_#{@payment.payment_number}.pdf",
                  type: "application/pdf",
                  disposition: "inline"
      end
    end
  end

  def webhook
    payload = request.body.read
    sig_header = request.env['HTTP_STRIPE_SIGNATURE']

    begin
      event = Stripe::Webhook.construct_event(
        payload,
        sig_header,
        StripePaymentService.webhook_secret
      )
    rescue JSON::ParserError, Stripe::SignatureVerificationError, ArgumentError
      head :bad_request
      return
    end

    service = StripePaymentService.new(Payment.new)
    service.handle_webhook_event(event)

    head :ok
  end

  def lookup
    paymentable_type = permitted_paymentable_type(params[:type])
    unless paymentable_type
      return render json: { error: 'Invalid record type' }, status: :unprocessable_entity
    end

    record = paymentable_type.constantize.find(params[:id])
    authorize! :read, record
    fee = FeeService.fee_for(paymentable_type, record)

    summary = build_payment_summary(paymentable_type, record, fee)

    render json: { summary: summary, amount: fee, standard_fee: fee }
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Record not found' }, status: :not_found
  rescue CanCan::AccessDenied
    render json: { error: 'Access denied' }, status: :forbidden
  end

  def record_payment
    paymentable_type = permitted_paymentable_type(params[:paymentable_type])
    unless paymentable_type
      return render json: { success: false, error: 'Invalid record type' }, status: :unprocessable_entity
    end

    paymentable_id = params[:paymentable_id].to_i
    payment_method = params[:payment_method].to_sym
    check_number = params[:check_number]
    payment_date = params[:payment_date]
    notes = params[:notes]
    override_reason = params[:override_reason]

    unless %w[cash check].include?(params[:payment_method])
      return render json: { success: false, error: 'Invalid payment method' }, status: :unprocessable_entity
    end

    paymentable = paymentable_type.constantize.find(paymentable_id)
    authorize! :create, Payment

    unless staff_record_payable?(paymentable, paymentable_type)
      return render json: { success: false, error: "This record is not awaiting payment" }, status: :unprocessable_entity
    end

    standard = FeeService.fee_for(paymentable_type, paymentable).to_d
    posted = params[:amount].to_d
    amount = if override_reason.present? && (current_user.admin? || current_user.has_role?('Manager'))
               posted
             elsif posted > 0 && (standard <= 0 || (posted - standard).abs < 0.01)
               posted
             else
               standard
             end

    user_id = case paymentable_type
              when 'Ticket', 'Inspection'
                current_user.id
              else
                paymentable.respond_to?(:user_id) ? paymentable.user_id : current_user.id
              end

    payment = Payment.create!(
      paymentable_type: paymentable_type,
      paymentable_id: paymentable_id,
      user_id: user_id,
      processed_by_id: current_user.id,
      amount: amount,
      status: :completed,
      payment_method: payment_method,
      notes: build_notes(check_number, notes, override_reason),
      processed_at: payment_date
    )

    update_record_after_payment(paymentable, paymentable_type, payment_date, check_number, amount)

    render json: { success: true, payment_id: payment.id, payment_number: payment.payment_number }
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "Record not found: #{e.message}"
    render json: { success: false, error: 'Record not found' }, status: :not_found
  rescue => e
    Rails.logger.error "Payment error: #{e.message}"
    render json: { success: false, error: e.message }, status: :unprocessable_entity
  end

  private

  def payment_receipt_pdf(payment)
    OfficePdf.payment_receipt(payment)
  end

  def payment_params
    permitted = params.require(:payment).permit(
      :paymentable_type, :paymentable_id, :payment_method, :notes
    )
    type = permitted_paymentable_type(permitted[:paymentable_type])
    permitted[:paymentable_type] = type
    permitted
  end

  def permitted_paymentable_type(type)
    PERMITTED_PAYMENTABLE_TYPES.include?(type.to_s) ? type.to_s : nil
  end

  def find_permit
    type = permitted_paymentable_type(params[:paymentable_type])
    return nil unless type && params[:paymentable_id].present?

    type.constantize.find_by(id: params[:paymentable_id])
  end

  def assign_payer(payment)
    if contractor_signed_in? && !user_signed_in?
      payment.contractor = current_contractor
    else
      payment.user = current_user
    end
  end

  def build_online_payment(permit)
    type = permitted_paymentable_type(params[:paymentable_type]) || permit.class.name
    payment = Payment.find_or_initialize_by(
      paymentable: permit,
      status: :pending,
      payment_method: :online
    )
    assign_payer(payment)
    payment.amount = server_side_amount(permit, type)
    payment.paymentable_type = type
    payment.paymentable_id = permit.id
    payment
  end

  def sync_stripe_return
    intent_id = params[:payment_intent].presence || @payment.stripe_payment_intent_id
    return if intent_id.blank? || @payment.completed?

    service = StripePaymentService.new(@payment)
    intent = service.retrieve_payment_intent(intent_id)
    if intent
      service.handle_payment_result(intent, intent_id)
    elsif service.last_error.present?
      flash.now[:alert] = "Could not check Stripe: #{service.last_error}"
    end
    @payment.reload
  end

  def start_stripe_checkout
    @stripe_service = StripePaymentService.new(@payment)
    return unless @stripe_service.enabled?

    @payment.payment_method = :online
    @payment.save if @payment.new_record? || @payment.changed?

    if @payment.stripe_payment_intent_id.present?
      existing = @stripe_service.retrieve_payment_intent(@payment.stripe_payment_intent_id)
      if existing
        case existing.status
        when "succeeded"
          @stripe_service.handle_payment_result(existing, existing.id)
          @payment.reload
          return
        when "requires_payment_method", "requires_confirmation", "requires_action", "processing"
          @stripe_intent = existing
          return
        end
      end
    end

    @stripe_intent = @stripe_service.create_payment_intent(
      return_url: payment_url(@payment, only_path: false)
    )
    if @stripe_intent.nil?
      detail = @stripe_service.last_error.presence || "Check STRIPE_SECRET_KEY / STRIPE_PUBLISHABLE_KEY and restart Rails."
      flash.now[:alert] = "Online payment could not start: #{detail}"
    end
  end

  def can_pay_online?(permit)
    return false unless permit
    return false if permit.respond_to?(:payments) && permit.payments.exists?(status: :completed)

    if contractor_signed_in? && !user_signed_in?
      contractor_owns_record?(permit) && (
        permit.respond_to?(:payment_required?) ? permit.payment_required? : permit.read_attribute(:status).to_i == 8
      )
    else
      user_signed_in?
    end
  end

  def authorize_payment_access!(payment)
    if user_signed_in?
      authorize! :read, payment
    elsif contractor_signed_in?
      unless payment.contractor_id == current_contractor.id || contractor_owns_record?(payment.paymentable)
        redirect_to root_path, alert: "You don't have permission to view this payment."
      end
    else
      redirect_to new_contractor_session_path, alert: "You need to sign in first."
    end
  end

  def server_side_amount(record, type)
    return 0 unless record && type

    FeeService.fee_for(type, record).to_d
  end

  def calculate_amount_due
    server_side_amount(find_permit, permitted_paymentable_type(params[:paymentable_type]))
  end

  def build_notes(check_number, notes, override_reason)
    parts = []
    parts << "Check ##{check_number}" if check_number.present?
    parts << "Override: #{override_reason}" if override_reason.present?
    parts << notes if notes.present?
    parts.join(' | ')
  end

  def staff_record_payable?(record, type)
    if record.respond_to?(:payments) && record.payments.completed.exists?
      return false
    end

    if %w[Building Electric Plumbing].include?(type)
      return record.read_attribute(:status).to_i == 8
    end

    true
  end

  def update_record_after_payment(record, type, payment_date, check_number, amount)
    case type
    when 'Ticket'
      record.update!(
        Fee: amount,
        Paid: true,
        Payment_Date: payment_date,
        Check_Number: check_number
      )
    when 'Inspection'
      record.update!(
        Reinspection_Fee: amount,
        Reinspection_Paid: true,
        Reinspection_Required: false
      )
    when 'Cofo'
      record.update!(Payment_Date: payment_date, Check_Number: check_number)
    when 'Certinspection'
      attrs = { Payment_Date: payment_date, Check_Number: check_number }
      attrs[:status] = Certinspection.statuses[:paid] if record.has_attribute?(:status)
      record.update_columns(attrs)
    when 'Building', 'Electric', 'Plumbing'
      record.update(Payment_Date: payment_date, Check_Number: check_number)
      if record.respond_to?(:mark_paid!) && record.status == 8
        record.mark_paid!
        record.save!
      end
    end
  end

  def build_payment_summary(type, record, fee)
    address = case type
              when 'Ticket' then "#{record.Street_Number} #{record.Street_Name}".strip
              when 'Inspection' then record.Permit
              when 'Cofo', 'Certinspection' then record.Permit || "#{record.Street_Number} #{record.Street_Name}".strip
              when 'Building', 'Electric', 'Plumbing' then "#{record.Street_Number} #{record.Street_Name}".strip
              else ''
              end

    title = case type
            when 'Ticket' then "Ticket: #{record.Issue || 'N/A'}"
            when 'Inspection' then "Inspection: #{record.InspectionType}"
            when 'Cofo' then "Certificate of Occupancy: #{record.CONumber}"
            when 'Certinspection' then "Certificate of Inspection: #{record.Permit}"
            when 'Building' then "Building Permit: #{record.Permit}"
            when 'Electric' then "Electric Permit: #{record.Permit}"
            when 'Plumbing' then "Plumbing Permit: #{record.Permit}"
            else type
            end

    title = ERB::Util.html_escape(title)
    address = ERB::Util.html_escape(address.presence || "N/A")
    "<strong>#{title}</strong><br>
     <strong>Address:</strong> #{address}<br>
     <strong>Amount Due:</strong> #{ERB::Util.html_escape(number_to_currency(fee))}".html_safe
  end
end
