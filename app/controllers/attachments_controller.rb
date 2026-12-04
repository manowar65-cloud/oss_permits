class AttachmentsController < ApplicationController
  MAX_FILE_SIZE = 10.megabytes
  PERMITTED_CONTENT_TYPES = [
    'application/pdf',
    'image/jpeg',
    'image/png',
    'image/gif',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'application/vnd.ms-excel',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'text/plain'
  ]

  ALLOWED_ATTACHABLE_TYPES = %w[Electric Building Plumbing Inspection Document].freeze

  before_action :set_attachment, only: [:show, :edit, :update, :destroy]
  before_action :authorize_attachment, only: [:show, :edit, :update, :destroy]

  def new
    @permit_type = "Attachments"
    @attachment = Attachment.new
    # Set attachable from params if present
    if params[:Permit_Type].present? && params[:permit_id].present?
      @attachment.attachable_type = params[:Permit_Type]
      @attachment.attachable_id = params[:permit_id]
    end
    respond_to do |format|
      format.html
      format.xml { render xml: @attachment }
    end
  end

  def create
    # Validate file before creating attachment
    if params[:attachment][:data].present?
      uploaded_file = params[:attachment][:data]

      # Size validation
      if uploaded_file.size > MAX_FILE_SIZE
        @attachment = Attachment.new
        @attachment.errors.add(:data, "File size exceeds maximum limit of 10MB")
        render :new, status: :unprocessable_content and return
      end

      # Content type validation
      unless PERMITTED_CONTENT_TYPES.include?(uploaded_file.content_type)
        @attachment = Attachment.new
        @attachment.errors.add(:data, "Invalid file type. Allowed types: PDF, JPEG, PNG, GIF, DOC, DOCX, XLS, XLSX, TXT")
        render :new, status: :unprocessable_content and return
      end

      # Magic byte validation
      unless valid_file_content?(uploaded_file)
        @attachment = Attachment.new
        @attachment.errors.add(:data, "File content does not match extension")
        render :new, status: :unprocessable_content and return
      end
    else
      @attachment = Attachment.new
      @attachment.errors.add(:data, "Please select a file to upload using the file browser")
      render :new, status: :unprocessable_content and return
    end

    @attachment = Attachment.new(attachment_params.except(:data))

    @attachment.data_file_description = params[:attachment][:data_file_description] if params[:attachment][:data_file_description].present?

    begin
      @attachment.data.attach(params[:attachment][:data])
      if @attachment.data.attached?
        @attachment.data_file_size = @attachment.data.byte_size
        @attachment.content_type = @attachment.data.content_type
        @attachment.data_file_description ||= @attachment.data.filename.to_s
      else
        @attachment.errors.add(:data, "File could not be attached")
      end
    rescue => e
      @attachment.errors.add(:data, "File could not be attached")
    end

    if params[:attachment][:attachable_type].present? && params[:attachment][:attachable_id].present?
      unless ALLOWED_ATTACHABLE_TYPES.include?(params[:attachment][:attachable_type])
        @attachment.errors.add(:attachable_type, "is not allowed")
        render :new, status: :unprocessable_content and return
      end
      @attachment.attachable_type = params[:attachment][:attachable_type]
      @attachment.attachable_id = params[:attachment][:attachable_id]
    end

    authorize! :create, @attachment

    respond_to do |format|
      if @attachment.save
        format.html { redirect_to @attachment, notice: "Attachment uploaded successfully" }
        format.xml { render xml: @attachment, status: :created, location: @attachment }
      else
        format.html { render :new, status: :unprocessable_content }
        format.xml { render xml: @attachment.errors, status: :unprocessable_content }
      end
    end
  end

  def show
    @permit_type = "Attachments"
    @attachment = Attachment.find(params[:id])
    respond_to do |format|
      format.html
      format.xml { render xml: @attachment }
    end
  end

  def edit
    @permit_type = "Attachments"
    @attachment = Attachment.find(params[:id])
  end

  def update
    if params[:attachment][:data].present? && params[:attachment][:data].is_a?(ActionDispatch::Http::UploadedFile)
      uploaded_file = params[:attachment][:data]

      # Size validation
      if uploaded_file.size > MAX_FILE_SIZE
        @attachment.errors.add(:data, "File size exceeds maximum limit of 10MB")
        render :edit, status: :unprocessable_content and return
      end

      # Content type validation
      unless PERMITTED_CONTENT_TYPES.include?(uploaded_file.content_type)
        @attachment.errors.add(:data, "Invalid file type. Allowed types: PDF, JPEG, PNG, GIF, DOC, DOCX, XLS, XLSX, TXT")
        render :edit, status: :unprocessable_content and return
      end

      # Magic byte validation
      unless valid_file_content?(uploaded_file)
        @attachment.errors.add(:data, "File content does not match extension")
        render :edit, status: :unprocessable_content and return
      end

      @attachment.data.purge if @attachment.data.attached?  # Remove old file if replacing
      @attachment.data.attach(params[:attachment][:data])
      if @attachment.data.attached?
        @attachment.data_file_size = @attachment.data.byte_size
        @attachment.content_type = @attachment.data.content_type
        @attachment.data_file_description = params[:attachment][:data_file_description] || @attachment.data.filename.to_s
        @attachment.updated_by = current_user.name
        @attachment.updated_at = Time.current
      else
        @attachment.errors.add(:data, "File could not be attached")
      end
    end

    respond_to do |format|
      if @attachment.update(attachment_params.except(:data))
        format.html { redirect_to @attachment, notice: "Attachment updated." }
        format.xml { render xml: @attachment, status: :ok }
      else
        format.html { render :edit, status: :unprocessable_content }
        format.xml { render xml: @attachment.errors, status: :unprocessable_content }
      end
    end
  end

  def destroy
    @attachment.destroy
    respond_to do |format|
      format.html { redirect_back fallback_location: attachments_path, notice: "Attachment destroyed." }
      format.xml { head :ok }
    end
  end

  private

  def set_attachment
    @attachment = Attachment.find(params[:id])
  end

  def authorize_attachment
    authorize! action_name.to_sym, @attachment
  rescue CanCan::AccessDenied
    redirect_to root_path, alert: "Access denied."
  end

  def attachment_params
    permitted = params.require(:attachment).permit(:attachable_type, :attachable_id, :name, :data_file_description, :content_type, :updated_by, :updated_at, :data)
    if permitted[:attachable_type].present? && !ALLOWED_ATTACHABLE_TYPES.include?(permitted[:attachable_type])
      permitted.delete(:attachable_type)
      permitted.delete(:attachable_id)
    end
    permitted
  end

  def valid_file_content?(file)
    # Read first few bytes to verify file type
    file.rewind
    magic_bytes = file.read(4)
    file.rewind

    bytes = magic_bytes.bytes
    case file.content_type
    when 'application/pdf'
      magic_bytes.start_with?('%PDF')
    when 'image/jpeg'
      bytes[0..1] == [0xFF, 0xD8]
    when 'image/png'
      bytes[0..3] == [0x89, 0x50, 0x4E, 0x47]
    when 'image/gif'
      magic_bytes.start_with?('GIF')
    else
      true # For other types, rely on content_type check
    end
  end
end