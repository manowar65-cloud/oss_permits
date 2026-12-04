  # app/controllers/appsettings_controller.rb
  class AppsettingsController < ApplicationController
    before_action :authenticate_user!
    before_action :require_admin!

    def edit
      @permitsetting = Appsetting.find(1)
    end

    def update
      @permitsetting = Appsetting.find(1)
      respond_to do |format|
        if @permitsetting.update(appsetting_params)
          flash[:notice] = 'Settings were successfully updated.'
          format.html { redirect_to controller: 'appsettings',id: 1, action: "edit" }
          format.xml { head :ok }
        else
          format.html {  redirect_to controller: 'appsettings',id: 1, action: "edit" }
          format.xml { render xml: @permitsetting.errors, status: :unprocessable_content }
        end
      end
    end

    private

    def require_admin!
      unless current_user&.admin?
        redirect_to root_path, alert: "Admin access required."
      end
    end

    def appsetting_params
      params.require(:appsetting).permit(
        :CityName, :TemplateFolder, :ViolationFolder, :DocFolder, :PlansFolder, :PlanCommand, :logo,
        :BuildingCMultiplier, :BuildingRMultiplier, :BuildingRMinimum,
        :ElectricMultiplier, :ElectricCMinimum, :ElectricRMinimum,
        :PlumbingCMinimum, :PlumbingMultiplier, :PlumbingRMinimum,
        :GasCMinimum, :GasMultiplier, :GasRMinimum,
        :FireCMinimum, :FireMultiplier, :FireRMinimum,
        :Util_Email, :Util_Email_CC, :address, :city, :state, :zip_code,
        :ReviewDeadlineDaysBuilding, :ReviewDeadlineDaysElectric,
        :ReviewDeadlineDaysPlumbing, :ReviewDeadlineDaysGas,
        :InspectionDeadlineDays, :ApprovalDeadlineDays,
        :AutoApprovalThresholdBuilding, :AutoApprovalThresholdElectric, :AutoApprovalThresholdPlumbing,
        :EmailNotificationsEnabled, :SmsNotificationsEnabled, :InAppNotificationsEnabled,
        :EscalationEnabled, :EscalationThresholdHours,
        :AutoTransitionEnabled, :AutoTransitionDelayHours,
        :InspectionReminderHours, :ApprovalReminderHours, :PaymentReminderHours,
        :PaymentGatewayEnabled, :PaymentTestMode, :PaymentMinimumAmount, :PaymentMaximumAmount
      )
    end
  end
