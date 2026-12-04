require "rails_helper"

# Thin LAN smoke: login + one index per type. Request specs cover the rest.
RSpec.feature "Smoke Tests", type: :feature do
  let(:admin) { create(:user, :admin) }

  before do
    create(:appsetting)
    create(:permitnumber)
    login_as(admin, scope: :user)
  end

  scenario "admin reaches the dashboard" do
    visit root_path
    expect(page).to have_content("Dashboard")
  end

  scenario "admin opens building, electric, and plumbing indexes" do
    visit permits_path(Permit_Type: "Building")
    expect(page).to have_content("Building")

    visit permits_path(Permit_Type: "Electric")
    expect(page).to have_content("Electric")

    visit permits_path(Permit_Type: "Plumbing")
    expect(page).to have_content("Plumbing")
  end

  scenario "admin opens contractors and users" do
    visit contractors_path
    expect(page).to have_content("Licensed Contractors")

    visit users_path
    expect(page).to have_content("Users")
  end
end
