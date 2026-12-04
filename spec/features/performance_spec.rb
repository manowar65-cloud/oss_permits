require "rails_helper"

RSpec.feature "Performance Testing", type: :feature do
  let(:user) { create(:user) }
  let(:admin) { create(:user, roles: ['admin']) }

  before(:each) do
    create(:appsetting)
    create(:permitnumber)
  end

  describe "Permit Listing Performance" do
    scenario "Building permit list loads quickly" do
      login_as(user, scope: :user)

      create_list(:building, 10)

      start_time = Time.now
      visit permits_path(Permit_Type: "Building")
      end_time = Time.now

      load_time = end_time - start_time

      expect(load_time).to be < 3.0
      expect(page).to have_content("Building")
    end

    scenario "Electric permit list loads quickly" do
      login_as(user, scope: :user)

      create_list(:electric, 10)

      start_time = Time.now
      visit permits_path(Permit_Type: "Electric")
      end_time = Time.now

      load_time = end_time - start_time

      expect(load_time).to be < 3.0
      expect(page).to have_content("Electric")
    end

    scenario "Plumbing permit list loads quickly" do
      login_as(user, scope: :user)

      create_list(:plumbing, 10)

      start_time = Time.now
      visit permits_path(Permit_Type: "Plumbing")
      end_time = Time.now

      load_time = end_time - start_time

      expect(load_time).to be < 3.0
      expect(page).to have_content("Plumbing")
    end
  end

  describe "User Management Performance" do
    scenario "User list loads efficiently" do
      login_as(admin, scope: :user)

      create_list(:user, 5)

      start_time = Time.now
      visit users_path
      end_time = Time.now

      load_time = end_time - start_time

      expect(load_time).to be < 2.0
      expect(page).to have_content("Users")
    end
  end

  describe "Contractor Management Performance" do
    scenario "Contractor list loads efficiently" do
      login_as(user, scope: :user)

      create_list(:contractor, 10)

      start_time = Time.now
      visit contractors_path
      end_time = Time.now

      load_time = end_time - start_time

      expect(load_time).to be < 2.0
      expect(page).to have_content("Contractors")
    end
  end

  describe "Dashboard Performance" do
    scenario "Dashboard loads quickly" do
      login_as(user, scope: :user)

      create(:building)
      create(:electric)
      create(:plumbing)

      start_time = Time.now
      visit dashboard_index_path
      end_time = Time.now

      load_time = end_time - start_time

      expect(load_time).to be < 2.0
      expect(page).to have_content("Dashboard")
    end
  end

  describe "Page Navigation" do
    scenario "Application handles multiple page navigations" do
      login_as(user, scope: :user)

      visit permits_path(Permit_Type: "Building")
      expect(page).to have_content("Building")

      visit contractors_path
      expect(page).to have_content("Contractors")

      visit users_path
      expect(page).to have_content("Users")

      visit dashboard_index_path
      expect(page).to have_content("Dashboard")
    end
  end

  describe "Permit Show Pages" do
    scenario "Building permit show page loads quickly" do
      building = create(:building)
      login_as(admin, scope: :user)

      start_time = Time.now
      visit permit_path(id: building.id, Permit_Type: "Building")
      end_time = Time.now

      load_time = end_time - start_time

      expect(load_time).to be < 2.0
      expect(page).to have_content("Building")
    end

    scenario "Electric permit show page loads quickly" do
      electric = create(:electric)
      login_as(admin, scope: :user)

      start_time = Time.now
      visit permit_path(id: electric.id, Permit_Type: "Electric")
      end_time = Time.now

      load_time = end_time - start_time

      expect(load_time).to be < 2.0
      expect(page).to have_content("Electric")
    end

    scenario "Plumbing permit show page loads quickly" do
      plumbing = create(:plumbing)
      login_as(admin, scope: :user)

      start_time = Time.now
      visit permit_path(id: plumbing.id, Permit_Type: "Plumbing")
      end_time = Time.now

      load_time = end_time - start_time

      expect(load_time).to be < 2.0
      expect(page).to have_content("Plumbing")
    end
  end

  describe "Asset Loading" do
    scenario "Page loads with CSS assets" do
      login_as(user, scope: :user)

      visit root_path

      expect(page).to have_css("link[rel='stylesheet']")
    end
  end
end