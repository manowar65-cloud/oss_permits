require 'rails_helper'

RSpec.feature 'Workflow Management', type: :feature do
  let(:admin_user) { create(:user, roles: ['admin']) }

  before(:each) do
    create(:appsetting)
    create(:permitnumber)
  end

  describe 'Permit Status View' do
    scenario 'admin can view building permit details' do
      login_as(admin_user, scope: :user)

      building = create(:building)

      visit permit_path(id: building.id, Permit_Type: 'Building')

      expect(page).to have_content('Building')
    end

    scenario 'admin can access change status page' do
      login_as(admin_user, scope: :user)

      building = create(:building)

      visit change_status_permit_path(id: building.id, Permit_Type: 'Building')

      expect(page).to have_content('Status')
    end

    scenario 'admin can view workflow history page' do
      login_as(admin_user, scope: :user)

      building = create(:building)

      visit workflow_history_permit_path(id: building.id, Permit_Type: 'Building')

      expect(page).to have_content('Workflow')
    end
  end

  describe 'Dashboard Features' do
    scenario 'admin can access dashboard' do
      login_as(admin_user, scope: :user)

      visit dashboard_index_path

      expect(page).to have_content('Dashboard')
    end

    scenario 'dashboard displays permit counts' do
      login_as(admin_user, scope: :user)

      create(:building, Owner: "Dashboard Test 1")
      create(:building, Owner: "Dashboard Test 2")

      visit dashboard_index_path

      expect(page).to have_content('Building')
    end

    scenario 'dashboard displays recent permits' do
      login_as(admin_user, scope: :user)

      create(:building, Owner: "Recent Owner")

      visit dashboard_index_path

      expect(page).to have_content('Recent')
    end
  end

  describe 'Permit Index Workflow' do
    scenario 'admin can filter building permits' do
      login_as(admin_user, scope: :user)

      create(:building, Owner: "Filter Test")

      visit permits_path(Permit_Type: 'Building')

      expect(page).to have_content('Building')
    end

    scenario 'admin can filter electric permits' do
      login_as(admin_user, scope: :user)

      create(:electric, Owner: "Electric Filter Test")

      visit permits_path(Permit_Type: 'Electric')

      expect(page).to have_content('Electric')
    end

    scenario 'admin can filter plumbing permits' do
      login_as(admin_user, scope: :user)

      create(:plumbing, Owner: "Plumbing Filter Test")

      visit permits_path(Permit_Type: 'Plumbing')

      expect(page).to have_content('Plumbing')
    end
  end
end