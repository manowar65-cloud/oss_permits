require "rails_helper"

RSpec.describe "db:seed" do
  it "creates separate mailing street columns and the lookup rows a blank town needs" do
    expect(Assessor.column_names).to include("MAILING_STREET_NUMBER", "MAILING_STREET_NAME", "STREET_NUMBER", "STREET_NAME")
    expect(Assessor.column_names).not_to include("PROPERTY_LOCATION", "SORT_PROPERTY_LOC", "ANNUAL_TAX", "LISTER_ACTIVITY_1")
    expect(Building.column_names).to include("Street_Name", "Street_Number", "Owner_Street")
    expect(Building.column_names).not_to include("Street")
    expect(Electric.column_names).to include("Street_Name")
    expect(Certinspection.column_names).to include("Street_Name")
    expect(ActiveRecord::Base.connection.table_exists?(:buildings_copy)).to be(false)
    expect(ActiveRecord::Base.connection.table_exists?(:violations_query)).to be(false)

    load Rails.root.join("db/seeds.rb")

    expect(Licenseclass.where(state: "MA", code: "A")).to exist
    expect(Licenseclass.where(state: "MA", code: "MP")).to exist
    expect(Licensetype.pluck(:Name)).to include("Electric", "Plumbing", "Gas", "Building")
    expect(Permittype.pluck(:Name)).to include("Building", "Electric")
    expect(Department.pluck(:Department)).to include("Building")
    expect(InspectionType.pluck(:Type)).to include("Final", "Rough")
    expect(Usegroup.where(usegroup: "R-3")).to exist
    expect(Constructiontype.where(Name: "5B")).to exist
    expect(Cotype.where(CoType: "Final")).to exist
    expect(Doctype.where(Document: "Denial")).to exist

    numbers = Permitnumber.find(1)
    expect(numbers.buildingnumber).to eq(1)
    expect(numbers.year).to eq(Date.current.strftime("%y"))

    setting = Appsetting.order(:id).last
    expect(setting.CityName).to eq(ENV.fetch("CITY_NAME", "Your City"))
    expect(setting.city).to eq(ENV.fetch("CITY_NAME", "Your City"))
    expect(setting.state).to eq(ENV.fetch("CITY_STATE", "MA"))
  end
end
