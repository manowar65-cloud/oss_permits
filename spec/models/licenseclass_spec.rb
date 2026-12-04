# spec/models/licenseclass_spec.rb
require 'spec_helper'

RSpec.describe Licenseclass, type: :model do
  it "has a valid factory" do
    licenseclass = create(:licenseclass)
    expect(licenseclass).to be_valid
  end

  it "seeds MA C, D, A1 electrical business, and C1 systems business" do
    Licenseclass.seed_catalog!
    expect(Licenseclass.find_by(state: "MA", code: "C").Name).to eq("Systems Contractor")
    expect(Licenseclass.find_by(state: "MA", code: "D").Name).to eq("Systems Technician")
    a1 = Licenseclass.find_by(state: "MA", code: "A1")
    expect(a1).to be_present
    expect(a1.Name).to match(/Electrical Business/i)
    c1 = Licenseclass.find_by(state: "MA", code: "C1")
    expect(c1).to be_present
    expect(c1.Name).to match(/Systems Business/i)
    expect(a1.slot).to eq("business")
    expect(c1.slot).to eq("business")
    expect(Licenseclass.options_for(trade: "Electric", slot: "applicant").flatten).not_to include("A1")
    expect(Licenseclass.options_for(slot: "business").flatten).to include("A1")
  end

  it "maps stored titles to catalog codes for selects" do
    Licenseclass.seed_catalog!
    expect(Licenseclass.selected_code("Master Plumber")).to eq("MP")
    expect(Licenseclass.selected_code("Master Electrician")).to eq("A")
    expect(Licenseclass.selected_code("NoLicense")).to eq("NoLicense")

    plumber_opts = Licenseclass.options_for(trade: ["Plumbing", "Gas"], current: "Master Plumber")
    expect(plumber_opts).to include(["MP — Master Plumber", "MP"])

    extra = Licenseclass.options_for(trade: "Electric", slot: "applicant", current: "NoLicense")
    expect(extra).to include(["NoLicense", "NoLicense"])
    expect(Licenseclass.catalog_code?("Master Plumber")).to be(true)
    expect(Licenseclass.catalog_code?("MP")).to be(true)
    expect(Licenseclass.catalog_code?("NotAClass")).to be(false)
  end
end
