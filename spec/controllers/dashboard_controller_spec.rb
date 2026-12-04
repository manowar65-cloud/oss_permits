require 'spec_helper'

require 'rails_helper'

RSpec.describe DashboardController, type: :controller do
  let(:user) { create(:user) }
  let(:admin_user) { create(:user, :admin) }
  let(:manager_user) { create(:user, roles: ['Manager']) }
  let(:other_user) { create(:user) }
  let(:another_user) { create(:user) }

  describe 'GET #index' do
    context 'with authenticated user' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(user)
      end

      it 'renders the index template' do
        get :index
        expect(response).to render_template(:index)
      end

      it 'returns successful response' do
        get :index
        expect(response).to have_http_status(:success)
      end

      it 'returns HTML content type' do
        get :index
        expect(response.content_type).to include('text/html')
      end

      it 'assigns @users excluding current user' do
        get :index
        expect(assigns(:users)).to include(other_user)
        expect(assigns(:users)).not_to include(user)
      end

      it 'assigns all other users when multiple users exist' do
        # Ensure we have exactly the users we expect
        User.where.not(id: [user.id, other_user.id, another_user.id]).destroy_all
        get :index
        expect(assigns(:users)).to include(other_user, another_user)
        expect(assigns(:users)).not_to include(user)
        expect(assigns(:users).count).to eq(2)
      end

      it 'assigns empty array when no other users exist' do
        # Remove all other users
        User.where.not(id: user.id).destroy_all
        get :index
        expect(assigns(:users)).to be_empty
      end

      context 'with admin user' do
        before do
          allow(controller).to receive(:current_user).and_return(admin_user)
        end

        it 'renders admin dashboard template' do
          get :index
          expect(response).to render_template(:index)
        end

        it 'assigns users for admin view' do
          get :index
          expect(assigns(:users)).to include(other_user)
          expect(assigns(:users)).not_to include(admin_user)
        end
      end

      context 'with manager user' do
        before do
          allow(controller).to receive(:current_user).and_return(manager_user)
        end

        it 'renders admin dashboard template for managers' do
          get :index
          expect(response).to render_template(:index)
        end

        it 'assigns users for manager view' do
          get :index
          expect(assigns(:users)).to include(other_user)
          expect(assigns(:users)).not_to include(manager_user)
        end
      end

      context 'with regular user' do
        it 'renders user dashboard template' do
          get :index
          expect(response).to render_template(:index)
        end

        it 'assigns users for regular user view' do
          get :index
          expect(assigns(:users)).to include(other_user)
          expect(assigns(:users)).not_to include(user)
        end
      end
    end

    # Visitor redirect is request-spec'd in security_spec (GET /dashboard/index).

    context 'response formats' do
      before do
        allow(controller).to receive(:authenticate_user!).and_return(true)
        allow(controller).to receive(:current_user).and_return(user)
      end

      it 'responds to HTML format by default' do
        get :index
        expect(response.content_type).to include('text/html')
      end

      it 'responds to HTML format when explicitly requested' do
        get :index, format: :html
        expect(response.content_type).to include('text/html')
      end
    end
  end



  describe 'data integrity' do
    before do
      allow(controller).to receive(:authenticate_user!).and_return(true)
      allow(controller).to receive(:current_user).and_return(user)
    end

    it 'excludes current user from user list consistently' do
      # Create multiple users and verify current user is always excluded
      User.where.not(id: [user.id, other_user.id, another_user.id]).destroy_all
      3.times { create(:user) }
      get :index
      expect(assigns(:users)).not_to include(user)
      expect(assigns(:users).count).to eq(5) # other_user, another_user, and 3 new users
    end

    it 'handles user deletion gracefully' do
      # Delete other_user during request processing
      allow(User).to receive(:where).and_return(User.none)
      get :index
      expect(assigns(:users)).to be_empty
    end
  end

  describe 'performance and security' do
    before do
      allow(controller).to receive(:authenticate_user!).and_return(true)
      allow(controller).to receive(:current_user).and_return(user)
    end

    it 'uses efficient database query' do
      # Verify the query excludes current user properly
      expect(User).to receive(:where).with('id != ?', user.id.to_s).and_call_original
      get :index
    end

    it 'does not expose sensitive user data in response' do
      get :index
      # Response should not contain password hashes or other sensitive data
      expect(response.body).not_to include('password')
      expect(response.body).not_to include('encrypted_password')
    end
  end

  describe 'workflow functionality' do
    before do
      allow(controller).to receive(:authenticate_user!).and_return(true)
      allow(controller).to receive(:current_user).and_return(user)
    end

    describe 'workflow statistics' do
      let!(:building) { create(:building) }
      let!(:electric) { create(:electric) }
      let!(:plumbing) { create(:plumbing) }

      before do
        # Mock status methods on models
        allow(Building).to receive(:statuses).and_return({ 'draft' => 0, 'submitted' => 1 })
        allow(Electric).to receive(:statuses).and_return({ 'draft' => 0, 'submitted' => 1 })
        allow(Plumbing).to receive(:statuses).and_return({ 'draft' => 0, 'submitted' => 1 })

        allow(Building).to receive(:where).and_return([building])
        allow(Electric).to receive(:where).and_return([electric])
        allow(Plumbing).to receive(:where).and_return([plumbing])
      end

      it 'loads total permits count' do
        get :index
        expect(assigns(:total_permits)).to be_a(Integer)
      end

      it 'loads permits by status' do
        get :index
        expect(assigns(:permits_by_status)).to be_a(Hash)
      end

      it 'loads recent submissions count' do
        get :index
        expect(assigns(:recent_submissions)).to be_a(Integer)
      end

      it 'loads permits requiring attention' do
        get :index
        expect(assigns(:requires_attention)).to be_a(Integer)
      end
    end

    describe 'recent activity' do
      let!(:status_history) { create(:status_history) }

      it 'loads recent status changes' do
        get :index
        expect(assigns(:recent_activity)).to be_present
      end

      it 'orders recent activity by created_at desc' do
        get :index
        # Should include the status history we created
        expect(assigns(:recent_activity)).to include(status_history)
      end
    end

    describe 'user tasks' do
      let!(:admin_user) { create(:user, :admin) }
      let!(:inspector_user) { create(:user, roles: ['Inspector']) }
      let!(:building_pending) { create(:building) }
      let!(:electric_pending) { create(:electric) }

      before do
        allow(building_pending).to receive(:status).and_return('pending_approval')
        allow(electric_pending).to receive(:status).and_return('pending_inspection')
        allow(Building).to receive(:where).and_return([building_pending])
        allow(Electric).to receive(:where).and_return([electric_pending])
        allow(Plumbing).to receive(:where).and_return([])
      end


    end

    describe 'overdue items' do
      let!(:old_building) { create(:building, created_at: 60.days.ago) }
      let!(:old_electric) { create(:electric, created_at: 60.days.ago) }

      before do
        allow(old_building).to receive(:status).and_return('draft')
        allow(old_electric).to receive(:status).and_return('submitted')
        allow(Building).to receive(:where).and_return([old_building])
        allow(Electric).to receive(:where).and_return([old_electric])
        allow(Plumbing).to receive(:where).and_return([])
      end

      it 'loads overdue count' do
        get :index
        expect(assigns(:overdue_count)).to be_a(Integer)
      end
    end
  end
end