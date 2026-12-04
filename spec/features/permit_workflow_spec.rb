require "rails_helper"

RSpec.feature "Permit Workflow", type: :feature do
  let(:admin) { create(:user, roles: ['admin']) }

  before(:each) do
    create(:appsetting)
    create(:permitnumber)
  end

  describe "Building Permit Form" do
    scenario "admin can navigate to new building permit form" do
      login_as(admin, scope: :user)

      parcel = create(:assessor)
      visit new_permit_path(Permit_Type: "Building", parcel: parcel.ACCOUNT_NO)

      expect(page).to have_content("APPLICATION TO CONSTRUCT")
    end

    scenario "admin can view building permit show page" do
      login_as(admin, scope: :user)

      building = create(:building, Owner: "John Doe", Street_Name: "123 Main St")

      visit permit_path(id: building.id, Permit_Type: "Building")

      expect(page).to have_content("John Doe")
    end
  end

  describe "Electric Permit Form" do
    scenario "admin can navigate to new electric permit form" do
      login_as(admin, scope: :user)

      parcel = create(:assessor)
      visit new_permit_path(Permit_Type: "Electric", parcel: parcel.ACCOUNT_NO)

      expect(page).to have_content("ELECTRIC WORK")
    end
  end

  describe "Plumbing Permit Form" do
    scenario "admin can navigate to new plumbing permit form" do
      login_as(admin, scope: :user)

      parcel = create(:assessor)
      visit new_permit_path(Permit_Type: "Plumbing", parcel: parcel.ACCOUNT_NO)

      expect(page).to have_content("WORK")
    end
  end

  describe "Contractor Management" do
    scenario "admin can navigate to contractors index" do
      login_as(admin, scope: :user)

      visit contractors_path

      expect(page).to have_content("Contractors")
    end

    scenario "admin can view contractor show page" do
      login_as(admin, scope: :user)

      contractor = create(:contractor, Firm: "ABC Services")

      visit contractor_path(id: contractor.id)

      expect(page).to have_content("ABC Services")
    end
  end

  describe "User Management" do
    scenario "admin can view users index" do
      login_as(admin, scope: :user)

      visit users_path

      expect(page).to have_content("Users")
    end
  end

  describe "Permit Listing" do
    scenario "admin can view building permits list" do
      login_as(admin, scope: :user)

      visit permits_path(Permit_Type: "Building")

      expect(page).to have_content("Building")
    end
  end
end