require "rails_helper"

RSpec.describe ContractorPermitQuery do
  let(:license) { rand(800_000..899_999) }
  let(:contractor) do
    create(
      :contractor,
      :online_access,
      LicenseNumber: license.to_s,
      LicenseClass: "Master Electrician"
    )
  end

  def issued_electric(number, status: 10, license_number: license)
    create(
      :electric,
      Permit: number,
      status: status,
      License_Number: license_number,
      License_Class: "Master Electrician",
      Description: "Electric #{number}"
    )
  end

  it "treats issued mixed-type permits as open and excludes closed, apps, and other contractors" do
    prefix = "Q#{rand(100..999)}"
    electrics = 3.times.map { |i| issued_electric("#{prefix}E#{i}") }
    plumbings = 2.times.map do |i|
      create(
        :plumbing,
        Permit: "#{prefix}P#{i}",
        status: 10,
        Plumber_License_Number: license.to_s,
        Description: "Plumbing #{i}"
      )
    end
    buildings = 2.times.map do |i|
      create(
        :building,
        Permit: "#{prefix}B#{i}",
        status: 10,
        Contractor_License: license.to_s,
        Description: "Building #{i}"
      )
    end
    create(:electric, Permit: "APP#{license.to_s.last(4)}", status: 0, License_Number: license, License_Class: "Master Electrician")
    create(:electric, Permit: "#{prefix}CL", status: 11, License_Number: license, License_Class: "Master Electrician")
    issued_electric("#{prefix}OT", license_number: license + 1)

    query = described_class.new(contractor)
    open_permits = query.for("open")

    expect(query.count("open")).to eq(7)
    expect(query.preview("open").size).to eq(5)
    expect(open_permits.map(&:Permit)).to match_array(
      electrics.map(&:Permit) + plumbings.map(&:Permit) + buildings.map(&:Permit)
    )
    expect(open_permits.map(&:Permit)).not_to include("APP#{license.to_s.last(4)}", "#{prefix}CL", "#{prefix}OT")
  end

  it "counts gas separately from plumbing" do
    create(:plumbing, Permit: "PLGAS01", status: 10, Permit_Type: "Gas", Plumber_License_Number: license.to_s)
    create(:plumbing, Permit: "PLUMB01", status: 10, Permit_Type: "Plumbing", Plumber_License_Number: license.to_s)
    expect(described_class.new(contractor).counts_by_type("open")).to include("Gas" => 1, "Plumbing" => 1)
  end

  it "lists approved and payment_required apps together under payment" do
    create(
      :electric,
      Permit: "APP#{license.to_s.last(4)}A",
      status: 4,
      License_Number: license,
      License_Class: "Master Electrician"
    )
    create(
      :electric,
      Permit: "APP#{license.to_s.last(4)}P",
      status: 8,
      License_Number: license,
      License_Class: "Master Electrician"
    )
    expect(described_class.new(contractor).count("payment")).to eq(2)
  end

  it "includes status 10 issued permits in open" do
    number = "I#{rand(10000..99999)}"
    issued_electric(number)
    expect(described_class.new(contractor).for("open").map(&:Permit)).to include(number)
  end
end
