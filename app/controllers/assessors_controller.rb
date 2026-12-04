class AssessorsController < ApplicationController
  skip_before_action :authenticate_any!, only: [:index, :show], raise: false
  before_action :set_parcel_page
  before_action :find_assessor, only: [:show, :edit, :update, :destroy]

  include Pagy::Backend

  helper_method :sort_column, :sort_direction

  def sort_direction
    %w[asc desc].include?(params[:direction]) ? params[:direction] : "asc"
  end

  def sort_column
    Assessor.column_names.include?(params[:sort]) ? params[:sort] : "ACCOUNT_NO"
  end

  def index
    query = Assessor.search(params[:street_name], params[:street_number], params[:parcel], sort_column, sort_direction)
    @pagy, @assessors = pagy(query, items: 20)
    respond_to do |format|
      format.html
      format.xml { render xml: @assessors }
    end
  end

  def show
    respond_to do |format|
      format.html
      format.xml { render xml: @assessor }
    end
  end

  def new
    @assessor = Assessor.new
  end

  def edit
  end

  def create
    @assessor = Assessor.new(assessor_params)
    if @assessor.save
      redirect_to @assessor, notice: "Parcel was successfully created."
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @assessor.update(assessor_params)
      redirect_to @assessor, notice: "Parcel was successfully updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @assessor.destroy
    redirect_to assessors_path, notice: "Parcel was deleted.", status: :see_other
  end

  private

  def set_parcel_page
    @permit_type = "Parcels"
    @menu = [["current"], [""], [""], [""], [""]]
  end

  def find_assessor
    @assessor = Assessor.find_by(ACCOUNT_NO: params[:id]) || Assessor.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    redirect_to assessors_path, alert: "Parcel not found."
  end

  def assessor_params
    params.require(:assessor).permit(
      :ACCOUNT_NO, :OWNER_NAME_1, :OWNER_NAME_2, :OWNER_NAME_3,
      :STREET_NUMBER, :STREET_NAME, :ZONING, :LIVING_UNITS, :CLASS, :STATE_CLASS,
      :NOTE_1, :NOTE_2, :NOTE_3, :NOTE_4,
      :MAILING_STREET_NUMBER, :MAILING_STREET_NAME, :MAILING_ADDRESS_1, :MAILING_ADDRESS_2,
      :CITY, :STATE_OR_COUNTRY, :ZIP_CODE
    )
  end
end