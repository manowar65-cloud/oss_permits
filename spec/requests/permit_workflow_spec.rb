require "rails_helper"

RSpec.describe "Permit application lifecycle", type: :request do
  include Warden::Test::Helpers

  let!(:setting) { create(:appsetting) }
  let!(:permitnumber) do
    Permitnumber.first || create(
      :permitnumber,
      id: 1,
      year: Date.current.year.to_s.last(2),
      appnumber: 500,
      electricnumber: 1000,
      buildingnumber: 2000,
      plumbingnumber: 3000,
      gasnumber: 4000
    )
  end
  let(:parcel) { create(:assessor) }

  after { Warden.test_reset! }

  def license
    rand(200_000..299_999)
  end

  def change_status(permit, type, status, as:)
    logout(:contractor)
    logout(:user)
    login_as as[:user], scope: as[:scope]
    patch update_status_permit_path(permit, Permit_Type: type), params: { status: status, reason: status.to_s }
  end

  shared_examples "trade lifecycle" do |factory, type, inspector_trait, contractor_attrs, permit_license|
    let(:inspector) { create(:user, inspector_trait) }
    let(:other_inspector) do
      inspector_trait == :electric_inspector ? create(:user, :plumbing_inspector) : create(:user, :electric_inspector)
    end
    let(:contractor) do
      create(:contractor, :online_access, LicenseNumber: license.to_s, **contractor_attrs)
    end
    let(:draft) do
      create(
        factory,
        Permit: "APP#{rand(1000..9999)}",
        status: 0,
        Parcel: parcel.ACCOUNT_NO,
        **permit_license.call(contractor)
      )
    end

    it "lets the contractor submit and the matching inspector review, request info, and approve" do
      change_status(draft, type, "submitted", as: { user: contractor, scope: :contractor })
      expect(response).to redirect_to(permit_path(id: draft.id, Permit_Type: type))
      expect(draft.reload.status).to eq(1)
      expect(draft.Permit).to start_with("APP")

      Warden.test_reset!
      change_status(draft, type, "under_review", as: { user: inspector, scope: :user })
      expect(draft.reload.status).to eq(2)

      Warden.test_reset!
      change_status(draft, type, "request_info", as: { user: inspector, scope: :user })
      expect(draft.reload.status).to eq(3)

      Warden.test_reset!
      change_status(draft, type, "under_review", as: { user: contractor, scope: :contractor })
      expect(draft.reload.status).to eq(2)

      Warden.test_reset!
      change_status(draft, type, "approved", as: { user: inspector, scope: :user })
      draft.reload
      expect(draft.status).to eq(8)
      expect(draft).to be_payment_required
    end

    it "does not let another trade's inspector start review" do
      draft.update_column(:status, 1)
      change_status(draft, type, "under_review", as: { user: other_inspector, scope: :user })
      expect(draft.reload.status).to eq(1)
    end

    it "lets the matching inspector reject a submitted application" do
      draft.update_column(:status, 1)
      change_status(draft, type, "rejected", as: { user: inspector, scope: :user })
      expect(draft.reload.status).to eq(12)
    end

    it "does not let the contractor reopen a rejected permit" do
      draft.update_column(:status, 12)
      login_as contractor, scope: :contractor
      get reopen_permit_path(draft, Permit_Type: type)
      expect(draft.reload.status).to eq(12)
    end
  end

  context "electric" do
    include_examples "trade lifecycle",
      :electric,
      "Electric",
      :electric_inspector,
      { LicenseClass: "Master Electrician", LicenseType: "Electric" },
      ->(c) { { License_Number: c.LicenseNumber, License_Class: c.LicenseClass } }
  end

  context "building" do
    include_examples "trade lifecycle",
      :building,
      "Building",
      :building_inspector,
      { LicenseClass: "Construction Supervisor", LicenseType: "Building" },
      ->(c) { { Contractor_License: c.LicenseNumber, Permit_Type: "Building" } }
  end

  context "plumbing" do
    include_examples "trade lifecycle",
      :plumbing,
      "Plumbing",
      :plumbing_inspector,
      { LicenseClass: "MP", LicenseType: "Plumbing" },
      ->(c) { { Plumber_License_Number: c.LicenseNumber, Plumber_License_Type: "MP", Permit_Type: "Plumbing" } }
  end

  context "gas" do
    include_examples "trade lifecycle",
      :plumbing,
      "Gas",
      :gas_inspector,
      { LicenseClass: "MG", LicenseType: "Gas" },
      ->(c) { { Plumber_License_Number: c.LicenseNumber, Plumber_License_Type: "MG", Permit_Type: "Gas" } }
  end

  it "assigns distinct APP numbers when two electric applications are created" do
    electrician = create(
      :contractor,
      :online_access,
      LicenseClass: "A",
      LicenseType: "Electric",
      LicenseNumber: license.to_s
    )
    login_as electrician, scope: :contractor

    attrs = {
      Parcel: parcel.ACCOUNT_NO,
      Street_Name: parcel.STREET_NAME,
      Street_Number: parcel.STREET_NUMBER,
      Owner: parcel.OWNER_NAME_1,
      signature: "Signed",
      Entry_Date: Time.current,
      License_Class: "A",
      License_Number: electrician.LicenseNumber,
      Description: "New service"
    }

    post permits_path, params: { Permit_Type: "Electric", parcel: parcel.ACCOUNT_NO, electric: attrs }
    expect(response).to redirect_to(a_string_matching(%r{/permits/})), response.body[0, 500]
    first = Electric.order(:id).last

    post permits_path, params: { Permit_Type: "Electric", parcel: parcel.ACCOUNT_NO, electric: attrs.merge(Description: "Second service") }
    expect(response).to redirect_to(a_string_matching(%r{/permits/}))
    second = Electric.order(:id).last

    expect(first.Permit).to start_with("APP")
    expect(second.Permit).to start_with("APP")
    expect(second.Permit).not_to eq(first.Permit)
  end
end
