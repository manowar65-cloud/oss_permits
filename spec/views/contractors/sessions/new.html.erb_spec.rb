require 'rails_helper'

RSpec.describe 'contractors/sessions/new', type: :view do
  before do
    # Mock Devise mapping
    allow(view).to receive(:resource_name).and_return(:contractor)
    allow(view).to receive(:resource).and_return(Contractor.new)
    allow(view).to receive(:resource_class).and_return(Contractor)
    allow(view).to receive(:devise_mapping).and_return(Devise.mappings[:contractor])
  end

  it 'renders the contractor login form' do
    render
    expect(rendered).to have_selector('form[action="/contractor/login"]')
    expect(rendered).to have_field('contractor[email]')
    expect(rendered).to have_field('contractor[password]')
  end

  it 'displays contractor login title' do
    render
    expect(rendered).to have_content('Contractor Login')
  end

  it 'has a link to staff login' do
    render
    expect(rendered).to have_link('Staff Login', href: new_user_session_path)
  end

  it 'has links for password recovery and registration' do
    render
    expect(rendered).to have_link('Forgot your password?', href: '/contractor/password/new')
    expect(rendered).to have_link('Need to create a password?', href: '/contractor/register')
  end

  it 'has a back to main site link' do
    render
    expect(rendered).to have_link('← Back to Main Site', href: root_path)
  end
end