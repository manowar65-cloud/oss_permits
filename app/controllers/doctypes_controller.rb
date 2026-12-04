class DoctypesController < ApplicationController
  
before_action :authenticate_user!
 
include Pagy::Backend

  def index
      # @myrole = Role.find(current_user.role_id)
  @permit_type =   "Templates"
  @menu=[[""],[""],["current"],[""],[""]]
  

    @templates = Doctype.all
    @model = @templates # For Search
    @pagy, @doctypes = pagy(@templates, items: 6)

 respond_to do |format|
      format.html # index.html.erb
      format.xml  { render :xml => @doctypes }

    end
  end
  def show
 @mypermit =   "Templates"


    @doctype = Doctype.find(params[:id])
  
    respond_to do |format|
      format.html # show.html.erb
      format.xml  { render :xml => @doctype }
      format.pdf
    end
  end



  
  def new
      @mypermit =   "Templates"
      # @myrole = Role.find(current_user.role_id)
   
    @doctype = Doctype.new
 

   @setting =  Appsetting.first
    respond_to do |format|
      format.html # new.html.erb
      format.xml  { render :xml => @doctype }
    end
  end


    def edit
    @mypermit =   "Templates"
        # @myrole = Role.find(current_user.role_id)
   
    if params[:DocType]
      @doctype = Doctype.find_by(Document: params[:DocType])
    else
      @doctype = Doctype.find(params[:id])
    end
    @setting =  Appsetting.first
  
    end

  def create
    @mypermit =   "Templates"
      # @myrole = Role.find(current_user.role_id)
   
    @doctype = Doctype.new(doctype_params)
    authorize! :create, @doctype

    respond_to do |format|
      if @doctype.save
       # flash[:notice] = 'doctype was successfully created.'
        #  @permitnumber.docnumber = @permitnumber.docnumber+1
        #  @permitnumber.save

        format.html {redirect_to(doctypes_url)}
        format.xml  { render :xml => @doctype, :status => :created, :location => @doctype }
      else
        format.html { render :action => "new" }
        format.xml  { render :xml => @doctype.errors, :status => :unprocessable_content }
      end
    end
  end


  def update
    @mypermit =   "Templates"
      # @myrole = Role.find(current_user.role_id)
    @doctype = Doctype.find(params[:id])

    respond_to do |format|
      if @doctype.update_attributes(params[:doctype])


        # flash[:notice] = 'doctype was successfully updated.'


       format.html {  redirect_to(doctypes_url)}
       format.xml  { head :ok }


      else
        format.html { render :action => "edit" }
        format.xml  { render :xml => @doctype.errors, :status => :unprocessable_content }
        format.pdf
      end
    end
  end



  def destroy
     @mypermit =   "Templates"
      #   @myrole = Role.find(current_user.role_id)
    @doctype = Doctype.find(params[:id])
    @doctype.destroy

    respond_to do |format|
      format.html { redirect_to(doctypes_url)}
      format.xml  { head :ok }
    end
  end

  private

  def doctype_params
    params.require(:doctype).permit(:Document, :Body)
  end
  end


