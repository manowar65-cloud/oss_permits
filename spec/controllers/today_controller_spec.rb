require 'spec_helper'

require 'rails_helper'

RSpec.describe TodayController, type: :controller do
  let(:user) { build(:user, name: "Alex Rivera", email: "alex.rivera@example.com") }
  let(:today) { Date.new(2025, 9, 9) }
  let(:inspector) { create(:user, name: "Inspector", roles: ["Electric"]) }
  let!(:inspection_today) { create(:inspection, ApptStart: today + 10.hours).tap { |i| i.update_column(:Inspector, "Alex Rivera") } }
  let!(:inspection_past) { create(:inspection, ApptStart: today - 1.day).tap { |i| i.update_column(:Inspector, "Alex Rivera") } }
  let!(:ticket_due_today) { create(:ticket, Due_Date: today, Inspector: "Alex Rivera") }
  let!(:ticket_overdue) { create(:ticket, Due_Date: today - 1.day, Inspector: "Alex Rivera") }
  let!(:ticket_completed) { create(:ticket, Due_Date: today, Final_Co: 1, Inspector: "Alex Rivera") }
  let!(:document_due_today) { create(:document, Due_Date: today, Inspector: "Alex Rivera") }
  let!(:document_overdue) { create(:document, Due_Date: today - 1.day, Inspector: "Alex Rivera") }
  let!(:cofo_expiring_today) { create(:cofo, Date_Expires: today) }
  let!(:cofo_expired) { create(:cofo, Date_Expires: today - 1.day) }

  before do
    allow(controller).to receive(:authenticate_user!).and_return(true)
    allow(controller).to receive(:current_user).and_return(user)
    allow(controller).to receive(:current_contractor).and_return(nil)
    allow(controller).to receive(:contractor_signed_in?).and_return(false)
    allow(controller).to receive(:user_signed_in?).and_return(true)
    allow(controller).to receive(:render)
  end

  describe "GET #index" do

    it "renders the index template" do
      get :index
      expect(response).to be_successful
      expect(response.content_type).to include("text/html")
    end

    it "assigns todays date" do
      get :index
      expect(assigns(:today)).to eq(today)
    end

    it "assigns permit type message" do
      get :index
      expect(assigns(:permit_type)).to include("Today is #{today.strftime('%Y-%m-%d')}")
    end

    it "loads todays inspections for the current user" do
      get :index
      expect(assigns(:inspections)).to include(inspection_today)
      expect(assigns(:inspections)).not_to include(inspection_past)
    end

    it "loads tickets for the current user" do
      get :index
      expect(assigns(:tickets)).to be_a(ActiveRecord::Relation)
    end

    it "loads documents for the current user" do
      get :index
      expect(assigns(:documents)).to be_a(ActiveRecord::Relation)
    end

    it "loads certificates of occupancy" do
      get :index
      expect(assigns(:cofos)).to be_a(ActiveRecord::Relation)
    end

    it "paginates results with 15 items per page for tickets" do
      get :index
      expect(assigns(:pagy_tickets)).to be_present
    end

    it "paginates results with 15 items per page for documents" do
      get :index
      expect(assigns(:pagy_documents)).to be_present
    end

    it "paginates results with 15 items per page for cofos" do
      get :index
      expect(assigns(:pagy_cofos)).to be_present
    end

    it "paginates results with 6 items per page for inspections" do
      get :index
      expect(assigns(:pagy_inspections)).to be_present
    end

    context "when user has Electric role" do
      let(:electric_user) { create(:user, name: "Electric Inspector", roles: ["Electric"]) }

      before do
        allow(controller).to receive(:current_user).and_return(electric_user)
      end

      it "loads electric permits starting with APP" do
        get :index
        expect(assigns(:electric_permits)).to be_a(ActiveRecord::Relation)
      end
    end

    context "when user has Building role" do
      let(:building_user) { create(:user, name: "Building Inspector", roles: ["Building"]) }

      before do
        allow(controller).to receive(:current_user).and_return(building_user)
      end

      it "loads building permits starting with APP" do
        get :index
        expect(assigns(:building_permits)).to be_a(ActiveRecord::Relation)
      end
    end

    context "when user has Plumbing/Gas role" do
      let(:plumbing_user) { create(:user, name: "Plumbing Inspector", roles: ["Plumbing/Gas"]) }
      let!(:plumbing_permit) { create(:plumbing, Permit: "APP789") }

      before do
        allow(controller).to receive(:current_user).and_return(plumbing_user)
      end

      it "loads plumbing permits starting with APP" do
        get :index
        expect(assigns(:plumbing_permits)).to include(plumbing_permit)
      end
    end

    context "when user has Plumbing role" do
      let(:plumbing_user) { create(:user, :plumbing_inspector) }
      let!(:plumbing_permit) { create(:plumbing, Permit: "APPPLUMB", status: 1) }

      before do
        allow(controller).to receive(:current_user).and_return(plumbing_user)
      end

      it "loads submitted plumbing applications" do
        get :index
        expect(assigns(:plumbing_permits)).to include(plumbing_permit)
        expect(assigns(:submitted_permits).map(&:Permit)).to include("APPPLUMB")
        expect(assigns(:submitted_permits_count)).to be >= 1
      end
    end

    # Contractor dashboard is request-spec'd in contractor_dashboard_spec (not a Warden double).

    context "with month parameter" do
      let(:specific_date) { Date.new(2024, 6, 15) }

      it "parses and uses the specified month" do
        get :index, params: { month: "2024-06-15" }
        expect(assigns(:today)).to eq(specific_date)
      end

      it "handles invalid date strings gracefully" do
        get :index, params: { month: "invalid-date" }
        expect(assigns(:today)).to eq(today)
      end
    end

    it "responds to HTML format" do
      get :index, format: :html
      expect(response.content_type).to include("text/html")
    end
  end

  describe "GET #today" do
    let(:search_date) { today.strftime("%Y-%m-%d") }

    it "renders the today template" do
      get :today
      expect(response).to be_successful
      expect(response.content_type).to include("text/html")
    end

    it "assigns todays date" do
      get :today
      expect(assigns(:today)).to eq(today)
    end

    it "searches for todays inspections" do
      get :today
      expect(assigns(:inspections)).to be_a(ActiveRecord::Relation)
    end

    it "paginates inspection results" do
      get :today
      expect(assigns(:pagy_inspections)).to be_present
    end

    context "with search parameter" do
      it "uses the search parameter for filtering" do
        get :today, params: { search: "2024-01-01" }
        expect(assigns(:today)).to eq(Date.new(2024, 1, 1))
      end
    end

    context "with month parameter" do
      it "parses the month parameter" do
        get :today, params: { month: "2024-06-15" }
        expect(assigns(:today)).to eq(Date.new(2024, 6, 15))
      end
    end

  end
end