require 'rails_helper'

RSpec.describe 'View Forms', type: :feature do
  let(:admin_user) { create(:user, :admin) }
  let(:setting) { create(:appsetting) }
  let(:parcel) { create(:assessor) }

  before do
    ActionController::Base.allow_forgery_protection = true
    setting
  end

  after do
    ActionController::Base.allow_forgery_protection = false
  end

  describe 'Building Permit Form' do
    before do
      login_as(admin_user, scope: :user)
      visit new_permit_path(Permit_Type: 'Building', parcel: parcel.ACCOUNT_NO)
    end

    it 'renders building form without CSRF errors' do
      expect(page).not_to have_content('Invalid authenticity token')
    end

    it 'has permit number field' do
      expect(page).to have_field('building[Permit]')
    end

    it 'has street address fields' do
      expect(page).to have_field('building[Street_Name]')
      expect(page).to have_field('building[Street_Number]')
      expect(page).to have_field('building[Parcel]')
    end

    it 'has owner fields' do
      expect(page).to have_field('building[Owner]')
      expect(page).to have_field('building[Owner_Phone]')
    end

    it 'has description field' do
      expect(page).to have_field('building[Description]')
    end

    it 'has form submit button' do
      expect(page).to have_selector('input[type="submit"]')
    end
  end

  describe 'Electric Permit Form' do
    before do
      login_as(admin_user, scope: :user)
      visit new_permit_path(Permit_Type: 'Electric', parcel: parcel.ACCOUNT_NO)
    end

    it 'renders electric form without CSRF errors' do
      expect(page).not_to have_content('Invalid authenticity token')
    end

    it 'has permit number field' do
      expect(page).to have_field('electric[Permit]', disabled: true)
    end

    it 'has address fields' do
      expect(page).to have_field('electric[Street_Name]')
      expect(page).to have_field('electric[Street_Number]')
    end

    it 'has owner field' do
      expect(page).to have_field('electric[Owner]')
    end

    it 'has occupancy type field' do
      expect(page).to have_select('electric[occupancy_type]')
    end
  end

  describe 'Plumbing Permit Form' do
    before do
      login_as(admin_user, scope: :user)
      visit new_permit_path(Permit_Type: 'Plumbing', parcel: parcel.ACCOUNT_NO)
    end

    it 'renders plumbing form without CSRF errors' do
      expect(page).not_to have_content('Invalid authenticity token')
    end

    it 'has permit number field' do
      expect(page).to have_field('plumbing[Permit]', disabled: true)
    end

    it 'has address fields' do
      expect(page).to have_field('plumbing[Street_Name]')
      expect(page).to have_field('plumbing[Street_Number]')
    end

    it 'has owner field' do
      expect(page).to have_field('plumbing[Owner]')
    end
  end

  describe 'CSP Security' do
    before do
      login_as(admin_user, scope: :user)
    end

    it 'payment modal button uses data attributes not inline handlers' do
      building = create(:building, status: 7)
      visit permit_path(building, Permit_Type: 'Building')

      expect(page).to have_selector('button.payment-modal-btn[data-permit-type]')
      expect(page).to have_selector('button.payment-modal-btn[data-permit-id]')
    end

    it 'permit forms do not use inline onclick for payment' do
      visit new_permit_path(Permit_Type: 'Electric', parcel: parcel.ACCOUNT_NO)
      expect(page).not_to have_selector('button[onclick*="showPaymentModal"]')
    end

    it 'building form uses data classes instead of inline fee handlers' do
      visit new_permit_path(Permit_Type: 'Building', parcel: parcel.ACCOUNT_NO)
      expect(page).not_to have_selector('[onkeyup*="getfee"]')
      expect(page).not_to have_selector('[onchange*="getfee"]')
      expect(page).not_to have_selector('[onclick*="getfire"]')
      expect(page).to have_selector('.js-building-fee')
      expect(page).to have_selector('#firebox.js-building-fire')
    end
  end

  describe 'Authorization on Forms' do
    let(:contractor) { create(:contractor) }

    it 'unauthenticated users redirected to login' do
      logout :user
      visit new_permit_path(Permit_Type: 'Electric', parcel: parcel.ACCOUNT_NO)
      expect(current_path).not_to eq(new_permit_path(Permit_Type: 'Electric'))
    end
  end

  describe 'Form Rendering' do
    before do
      login_as(admin_user, scope: :user)
    end

    it 'renders permit index without errors' do
      visit permits_path
      expect(page).to have_content('Permits')
    end

    it 'renders new permit page for building' do
      visit new_permit_path(Permit_Type: 'Building', parcel: parcel.ACCOUNT_NO)
      expect(page).to have_content('APPLICATION TO CONSTRUCT')
    end
  end
end
