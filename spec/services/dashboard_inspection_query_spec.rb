require "rails_helper"

RSpec.describe DashboardInspectionQuery do
  let(:inspector) { create(:user, :electric_inspector, name: "Query Inspector") }

  it "returns open inspections assigned to a staff user" do
    mine = create(:inspection, Inspector: "Query Inspector", Pass: false, Fail: false, ApptStart: 1.day.from_now)
    create(:inspection, Inspector: "Someone Else", Pass: false, Fail: false, ApptStart: 1.day.from_now)
    create(:inspection, Inspector: "Query Inspector", Pass: true, Fail: false, ApptStart: 1.day.ago)

    result = described_class.for_staff(inspector)
    expect(result).to include(mine)
    expect(result.map(&:Inspector).uniq).to eq(["Query Inspector"])
  end

  it "includes inspections completed in the last two days and skips older ones" do
    recent = create(:inspection, Inspector: "Query Inspector", Pass: true, Fail: false, ApptStart: 1.day.ago)
    create(:inspection, Inspector: "Query Inspector", Pass: true, Fail: false, ApptStart: 5.days.ago)

    result = described_class.for_staff(inspector)
    expect(result).to include(recent)
    expect(result.map { |i| i.ApptStart.to_date }).not_to include(5.days.ago.to_date)
  end

  it "lists today's inspections before later days for staff" do
    later = create(:inspection, Inspector: "Query Inspector", Pass: false, Fail: false, ApptStart: 2.days.from_now.change(hour: 10))
    today = create(:inspection, Inspector: "Query Inspector", Pass: false, Fail: false, ApptStart: Time.current.change(hour: 15))

    result = described_class.for_staff(inspector).to_a
    expect(result.index(today)).to be < result.index(later)
  end

  it "returns open inspections on a contractor's permits" do
    contractor = create(:contractor, :online_access, LicenseNumber: "811111", LicenseClass: "Master Electrician")
    own = create(:electric, Permit: "QINSOWN", status: 10, License_Number: "811111", License_Class: "Master Electrician")
    create(:electric, Permit: "QINSOTH", status: 10, License_Number: "822222", License_Class: "Master Electrician")
    mine = create(:inspection, Permit: own.Permit, permitType: "Electric", Pass: false, Fail: false, ApptStart: Time.current)
    create(:inspection, Permit: "QINSOTH", permitType: "Electric", Pass: false, Fail: false, ApptStart: Time.current)

    result = described_class.for_contractor(contractor)
    expect(result).to include(mine)
    expect(result.map(&:Permit)).to include("QINSOWN")
    expect(result.map(&:Permit)).not_to include("QINSOTH")
  end

  it "does not list building inspections for an electrical contractor with the same license number" do
    contractor = create(
      :contractor,
      :online_access,
      LicenseNumber: "28939",
      LicenseClass: "E"
    )
    create(:electric, Permit: "E28939A", status: 10, License_Number: "28939", License_Class: "E")
    create(:building, Permit: "B28939A", status: 10, Contractor_License: "28939")
    electric_insp = create(
      :inspection,
      Permit: "E28939A",
      permitType: "Electric",
      Pass: false,
      Fail: false,
      ApptStart: Time.current
    )
    create(
      :inspection,
      Permit: "B28939A",
      permitType: "Building",
      Pass: false,
      Fail: false,
      ApptStart: Time.current,
      PermitDescription: "Building final"
    )

    result = described_class.for_contractor(contractor)
    expect(result).to include(electric_insp)
    expect(result.map(&:permitType)).to all(eq("Electric"))
    expect(result.map(&:Permit)).not_to include("B28939A")
  end
end
