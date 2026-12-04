require 'rails_helper'

RSpec.describe 'dashboard/index', type: :view do
  let(:admin_user) { double('User', admin?: true, inspector?: false, has_role?: ->(role) { role == 'Manager' }, name: 'Admin User', roles: ['Manager']) }
  let(:inspector_user) { double('User', admin?: false, inspector?: true, has_role?: ->(_) { false }, name: 'Inspector User', roles: ['Electric']) }
  let(:clerk_user) { double('User', admin?: false, inspector?: false, has_role?: ->(role) { role == 'Clerk' }, name: 'Clerk User', roles: ['Clerk']) }

  before do
    assign(:total_permits, 100)
    assign(:requires_attention, 25)
    assign(:recent_submissions, 15)
    assign(:overdue_count, 5)
    assign(:permits_by_type, { building: 40, electric: 35, plumbing: 25 })
    assign(:my_permits, [double(Permit: 'E001', status: 'pending', updated_at: Time.current)])
    assign(:my_inspections, [double(InspectionType: 'Rough', ApptStart: Time.current + 1.day, Permit: 'E001')])
    assign(:pipeline_stats, { building: 10, electric: 8, plumbing: 7 })
    assign(:users, [])
    assign(:recent_activity, [])
    assign(:my_tasks, [])
    assign(:draft_count, 5)
    assign(:submitted_permits_count, 10)
    assign(:under_review_count, 3)
    assign(:approved_count, 7)
    assign(:payment_required_count, 2)
    assign(:overdue_documents_count, 1)
    assign(:draft_permits, [])
    assign(:submitted_permits, [])
    assign(:under_review_permits, [])
    assign(:approved_permits, [])
    assign(:payment_required_permits, [])
    assign(:open_permits, [])
    assign(:open_permits_total, 0)
    assign(:overdue_documents, [])
    assign(:expired_cos, [])
    assign(:expired_cos_count, 0)
    assign(:expired_cis, [])
    assign(:expired_cis_count, 0)
    assign(:scheduled_inspections, [])
    assign(:scheduled_inspections_total, 0)
    allow(view).to receive(:contractor_signed_in?).and_return(false)
  end

  context 'admin/manager' do
    before do
      allow(view).to receive(:current_user).and_return(double(admin?: true, inspector?: false, has_role?: ->(_) { false }, name: 'Admin User'))
    end

    it 'renders stats and analytics' do
      render
      expect(rendered).to have_css('.stat-card', minimum: 4)
    end
  end

  context 'inspector' do
    before do
      allow(view).to receive(:current_user).and_return(double(admin?: false, inspector?: true, roles: ['Electric'], has_role?: ->(_) { false }, name: 'Inspector User'))
    end

    it 'renders pipeline table' do
      render
      expect(rendered).to have_css('.pipeline-section')
      expect(rendered).to have_css('table')
    end
  end

  context 'clerk' do
    before do
      allow(view).to receive(:current_user).and_return(double(admin?: false, inspector?: false, has_role?: ->(role) { role == 'Clerk' }, name: 'Clerk User'))
    end

    it 'renders pipeline stats' do
      render
      expect(rendered).to have_css('.pipeline-section')
      expect(rendered).to have_selector('[data-pipeline-stats]')
    end
  end
end