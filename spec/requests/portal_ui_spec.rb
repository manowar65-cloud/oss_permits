require "rails_helper"

RSpec.describe "Portal UI (contractor first, shared surfaces)", type: :request do
  include Warden::Test::Helpers

  let(:license) { rand(700_000..799_999) }
  let(:contractor) do
    create(
      :contractor,
      :online_access,
      LicenseNumber: license.to_s,
      LicenseClass: "Master Electrician",
      LicenseType: "Electric",
      Name: "Portal Contractor",
      Firm: "Portal Electric LLC"
    )
  end

  after { Warden.test_reset! }

  describe "shared layout" do
    it "loads portal.css for signed-in contractors" do
      login_as contractor, scope: :contractor
      get contractor_dashboard_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("portal")
      expect(File.exist?(Rails.root.join("app/assets/stylesheets/portal.css"))).to be(true)
      expect(File.read(Rails.root.join("app/views/layouts/application.html.erb"))).to include("portal")
    end

    it "does not put a second Home under Inspection Services" do
      login_as contractor, scope: :contractor
      get contractor_dashboard_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Inspection Services")
      expect(response.body).to include("home-nav-item")
      expect(response.body).not_to include("🏠 Home")
    end

    it "puts Logout in a profile menu, not under the header title" do
      login_as contractor, scope: :contractor
      get contractor_dashboard_path

      expect(response.body).to include("profile-menu")
      expect(response.body).to include("fa-user-circle")
      expect(response.body).not_to include("Welcome, Portal Contractor")
    end

    it "puts Preferences under My Account for inspectors" do
      inspector = create(:user, :electric_inspector)
      login_as inspector, scope: :user
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("profile-menu")
      expect(response.body).to include("My Account")
      expect(response.body).to include(edit_user_path(inspector))
      expect(response.body).to include("Preferences")
      expect(response.body).to include(preferences_path)
    end

    it "uses compact dashboard hero and stat spacing" do
      css = Rails.root.join("app/assets/stylesheets/portal.css").read
      expect(css).to match(/\.portal-hero[^{]*\{[^}]*padding:\s*0\.7rem/)
      expect(css).to match(/\.portal-stat[^{]*\{[^}]*padding:\s*0\.6rem/)
      expect(css).to match(/\.portal-card-count[^{]*\{[^}]*font-size:\s*1\.25rem/)
    end

    it "shrinks dashboard permit action buttons" do
      css = Rails.root.join("app/assets/stylesheets/portal.css").read
      expect(css).to include(".permit-item-actions")
      expect(css).to match(/\.permit-item-actions \.btn[^}]*padding:\s*0\.12rem 0\.38rem/)
      expect(css).to match(/\.permit-item-actions \.btn[^}]*font-size:\s*0\.7rem/)
    end
  end

  describe "contractor dashboard" do
    it "uses portal markup, empty states, and keeps the existing links" do
      login_as contractor, scope: :contractor
      get contractor_dashboard_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("portal-page")
      expect(response.body).to include("portal-empty")
      expect(response.body).to include("Contractor Dashboard")
      expect(response.body).to include("Portal Contractor")
      expect(response.body).to include("Quick Actions")
      expect(response.body).to include("Open Permits")
      expect(response.body).to include(assessors_path)
      expect(response.body).to include("New Permit from Parcel")
      expect(response.body).to include("New Permit From Bldg Permit")
    end

    it "still lists open permits and type View-all links after the restyle" do
      create(:electric, Permit: "PE#{license}", status: 10, License_Number: license, License_Class: "Master Electrician", Description: "Open electric")
      login_as contractor, scope: :contractor
      get contractor_dashboard_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("portal-page")
      expect(response.body).to include("Open electric")
      expect(response.body).to include("Permit_Type=Electric")
      expect(response.body).to include("open=1")
    end
  end

  describe "shared permit index (contractor and staff)" do
    it "uses the portal heading on the contractor type index" do
      login_as contractor, scope: :contractor
      get permits_path(Permit_Type: "Electric")

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Electric Permits")
      expect(response.body).to include("permit-type-header")
      expect(response.body).to include("portal-heading")
    end

    it "uses the same heading on the staff type index" do
      inspector = create(:user, :electric_inspector)
      login_as inspector, scope: :user
      get permits_path(Permit_Type: "Electric")

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Electric Permits")
      expect(response.body).to include("portal-heading")
    end
  end

  describe "shared permit show" do
    it "uses portal heading and table classes for the owning contractor" do
      permit = create(
        :electric,
        status: 10,
        License_Number: license,
        License_Class: "Master Electrician",
        Description: "Show permit"
      )
      create(:payment, paymentable: permit, amount: 40, payment_method: :online, status: :completed, contractor: contractor)

      login_as contractor, scope: :contractor
      get permit_path(permit, Permit_Type: "Electric")

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("portal-heading")
      expect(response.body).to include("portal-table")
      expect(response.body).to include("Payment History")
      expect(response.body).to include("Download Receipt")
    end
  end

  describe "shared payment pages" do
    it "wraps checkout in portal-page for the owning contractor" do
      permit = create(
        :electric,
        status: 8,
        Fee: 50,
        License_Number: license,
        License_Class: "Master Electrician"
      )
      login_as contractor, scope: :contractor

      allow(StripePaymentService).to receive(:configured?).and_return(false)
      get new_payment_path(paymentable_type: "Electric", paymentable_id: permit.id)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Make Payment")
      expect(response.body).to include("portal-page")
    end
  end

  describe "full-width indexes (same chrome as permits)" do
    let(:admin) { create(:user, :admin) }

    before { login_as admin, scope: :user }

    {
      "Certificate Inspections" => -> { get certinspections_path },
      "Certificates of Occupancy" => -> { get cofos_path },
      "Parcels" => -> { get assessors_path },
      "Tickets" => -> { get tickets_path },
      "Documents" => -> { get documents_path },
      "Inspections" => -> { get inspections_path },
      "Contractors" => -> { get contractors_path },
      "Templates" => -> { get doctypes_path }
    }.each do |label, request_fn|
      it "uses the portal index heading and full-width table on #{label}" do
        instance_exec(&request_fn)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("portal-heading")
        expect(response.body).to include("portal-index")
        expect(response.body).to include("portal-table")
      end
    end

    it "forces index tables to fill the content width" do
      css = Rails.root.join("app/assets/stylesheets/portal.css").read
      expect(css).to include(".portal-index")
      expect(css).to match(/#gradient-style[^{]*\{[^}]*width:\s*100%/)
      expect(css).to match(/#newspaper-a[^{]*\{[^}]*width:\s*100%/)
    end

    it "does not paint thead pagination white (parcels chips stay the reference)" do
      css = Rails.root.join("app/assets/stylesheets/portal.css").read
      # Sort-column links stay white. Pagination lives in an earlier thead row
      # on CI / permits / tickets; a blanket `thead a { color: #fff }` made those
      # numbers invisible. Parcels keep pagy outside the table.
      expect(css).not_to match(/#gradient-style thead a\s*,/)
      expect(css).to include("#gradient-style thead tr:last-child a")
      expect(css).to include(".portal-table thead tr.portal-thead a")
      expect(css).to match(/thead tr:last-child a[\s\S]*color:\s*#fff\s*!important/)
    end

    it "renders pagy chips inside the Certificate Inspections thead" do
      assessor = create(:assessor)
      21.times { create(:certinspection, assessor: assessor, Parcel: assessor.ACCOUNT_NO) }

      get certinspections_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("modern-pagination")
      expect(response.body).to match(/class="pagy[^"]*"/)
      expect(response.body).to include("aria-current")
    end
  end

  describe "staff dashboard and today" do
    it "uses portal hero markup on the staff dashboard" do
      inspector = create(:user, :electric_inspector)
      login_as inspector, scope: :user
      get dashboard_index_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("portal-page")
      expect(response.body).to include("portal-hero")
    end
  end

  describe "form restyle throughout the app" do
    let(:admin) { create(:user, :admin) }

    before do
      create(:appsetting)
      login_as admin, scope: :user
    end

    def expect_portal_form_chrome(body, heading)
      expect(body).to include("portal-page")
      expect(body).to include("portal-form")
      expect(body).to include("portal-heading")
      expect(body).to include("form-actions")
      expect(body).to include(heading)
    end

    it "unifies form CSS on the navy portal palette" do
      css = Rails.root.join("app/assets/stylesheets/portal.css").read
      expect(css).to include(".portal-form")
      expect(css).to include(".form-section")
      expect(css).to include(".form-actions")
      expect(css).to include(".form-input")
      expect(css).to include(".form-row")
      expect(css).to match(/\.form-input:focus[^{]*\{[^}]*border-color:\s*var\(--portal-accent\)/)
      expect(css).not_to include("#667eea")
    end

    it "styles the new electric permit form (contractor New Permit path)" do
      parcel = create(:assessor)
      login_as contractor, scope: :contractor
      get contractor_dashboard_path
      expect(response.body).to include(assessors_path)

      get new_permit_path(Permit_Type: "Electric", parcel: parcel.ACCOUNT_NO)
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "New Electric Permit")
      expect(response.body).to include('class="btn btn-primary"')
      expect(response.body).not_to match(/<table[^>]*id="gradient-style"[^>]*>\s*<tr>\s*<th[^>]*>\s*<input[^>]*type="submit"/m)
    end

    it "styles the new building permit form" do
      parcel = create(:assessor)
      get new_permit_path(Permit_Type: "Building", parcel: parcel.ACCOUNT_NO)
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "New Building Permit")
      expect(response.body).to include("js-building-fee")
    end

    it "styles permit edit" do
      permit = create(:electric, status: 0, License_Number: license, License_Class: "Master Electrician")
      get edit_permit_path(permit, Permit_Type: "Electric")
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "Edit Electric Permit")
    end

    it "styles inspection new and edit as stacked form rows" do
      create(:inspection_type)
      get new_inspection_path
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "New Inspection")
      expect(response.body).to include("form-group")
      expect(response.body).to include("form-input")
      expect(response.body).not_to include("form-table")

      inspection = create(:inspection)
      get edit_inspection_path(inspection)
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "Edit Inspection")
    end

    it "styles ticket new and edit" do
      get new_ticket_path
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "New Ticket")

      ticket = create(:ticket)
      get edit_ticket_path(ticket)
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "Edit Ticket")
    end

    it "styles document new from a parcel and document edit" do
      assessor = create(:assessor)
      get new_document_path(Parcel: assessor.ACCOUNT_NO)
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "New Document")

      document = create(:document)
      get edit_document_path(document)
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "Edit Document")
    end

    it "styles contractor new and edit" do
      get new_contractor_path
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "New Contractor")

      staff_contractor = create(:contractor)
      get edit_contractor_path(staff_contractor)
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "Edit Contractor")
    end

    it "styles user new and edit" do
      get new_user_path
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "New User")

      other = create(:user)
      get edit_user_path(other)
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "Edit User")
    end

    it "styles change-status from a permit" do
      permit = create(:electric, status: 2, Permit: "APPFORM1")
      get change_status_permit_path(permit, Permit_Type: "Electric")
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "Change Permit Status")
      expect(response.body).not_to include("linear-gradient(135deg, #f8f9fa")
    end

    it "styles preferences" do
      get preferences_path
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "My Preferences")
    end

    it "styles settings fee forms" do
      get new_settings_certificate_fee_path
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "New Certificate Fee")

      fee = CertificateFee.create!(certificate_type: "cofo", fee: 100, is_active: true)
      get edit_settings_certificate_fee_path(fee)
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "Edit Certificate Fee")
    end

    it "styles CO, CI, template, and attachment forms" do
      building = create(:building, Temp_Co: true)
      create(:cotype)
      get new_cofo_path(building_id: building.id)
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "New Certificate of Occupancy")

      assessor = create(:assessor)
      get new_certinspection_path(Parcel: assessor.ACCOUNT_NO)
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "New Certificate of Inspection")

      get new_doctype_path
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "New Template")

      get new_attachment_path(attachable_type: "Electric", attachable_id: create(:electric).id)
      expect(response).to have_http_status(:ok)
      expect_portal_form_chrome(response.body, "New Attachment")
    end
  end
end
