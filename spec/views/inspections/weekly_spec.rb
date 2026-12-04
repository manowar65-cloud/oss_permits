require 'rails_helper'

RSpec.describe "inspections/weekly", type: :view do
  include Devise::Test::ControllerHelpers

  let(:inspector) { create(:user, name: 'Test Inspector') }
  let(:inspections) { create_list(:inspection, 3, Inspector: inspector.name) }

  before do
    @request.env["devise.mapping"] = Devise.mappings[:user]
    allow(view).to receive(:current_user).and_return(inspector)
    allow(view).to receive(:devise_mapping).and_return(Devise.mappings[:user])
    assign(:today, Date.today)
    assign(:inspections, inspections)
  end

  it "renders the weekly inspections header" do
    render
    expect(rendered).to include('Weekly Inspections')
  end

  it "displays the current month" do
    render
    expect(rendered).to include(Date.today.strftime("%B %Y"))
  end

  it "renders navigation links for previous and next month" do
    render
    expect(rendered).to include('Previous')
    expect(rendered).to include('Next')
  end

  it "renders the calendar partial" do
    render
    expect(rendered).to have_selector('#calendar')
  end
end