require 'rails_helper'

RSpec.describe "inspections/calendar", type: :view do
  include Devise::Test::ControllerHelpers

  let(:admin_user) { create(:user, :admin) }
  let(:inspector) { create(:user, name: 'Test Inspector') }

  before do
    @request.env["devise.mapping"] = Devise.mappings[:user]
    allow(view).to receive(:current_user).and_return(inspector)
    allow(view).to receive(:devise_mapping).and_return(Devise.mappings[:user])
    assign(:today, Date.today)
  end

  it "renders the calendar container" do
    render
    expect(rendered).to have_selector('#calendar')
  end

  it "includes data-events-url for fetching inspections" do
    render
    expect(rendered).to include('data-events-url')
  end

  it "includes the inspections_form JavaScript" do
    render
    expect(rendered).to include('inspections_form')
  end
end

RSpec.describe "inspections/_calendar", type: :view do
  include Devise::Test::ControllerHelpers

  let(:inspector) { create(:user, name: 'Test Inspector') }

  before do
    @request.env["devise.mapping"] = Devise.mappings[:user]
    allow(view).to receive(:current_user).and_return(inspector)
    allow(view).to receive(:devise_mapping).and_return(Devise.mappings[:user])
  end

  it "renders a calendar div" do
    render
    expect(rendered).to have_selector('#calendar')
  end

  it "sets data-events-url attribute" do
    render
    expect(rendered).to match(/data-events-url=.*get_inspections/)
  end

  it "renders the loading indicator" do
    render
    expect(rendered).to have_selector('#loading', visible: :all)
  end
end