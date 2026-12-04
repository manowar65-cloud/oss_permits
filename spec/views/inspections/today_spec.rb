require 'rails_helper'

RSpec.describe "inspections/today", type: :view do
  it "renders successfully" do
    assign(:inspections, [])
    render
    expect(rendered).to be_present
  end
end