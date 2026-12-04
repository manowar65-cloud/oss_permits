class ContractorAccountsController < ApplicationController
  def edit
    @contractor = current_contractor
  end

  def update
    @contractor = current_contractor
    if @contractor.update(account_params)
      bypass_sign_in(@contractor, scope: :contractor) if @contractor.saved_change_to_encrypted_password?
      redirect_to contractor_account_path, notice: "Your account was updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def account_params
    params.require(:contractor).permit(
      :Name, :Firm, :Address, :City, :State, :Zip, :Phone, :Email,
      :password, :password_confirmation
    )
  end
end
