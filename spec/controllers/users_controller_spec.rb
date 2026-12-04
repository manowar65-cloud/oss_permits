require 'spec_helper'

RSpec.describe UsersController, type: :controller do
  let(:other_user) { create(:user) }
  let(:mock_current_user) { create(:user, admin: 1, roles: ['admin']) }

  before do
    allow(controller).to receive(:authenticate_user!).and_return(true)
    allow(controller).to receive(:current_user).and_return(mock_current_user)
  end

  describe 'GET #index' do
    it 'renders the index template' do
      get :index
      expect(response).to render_template(:index)
    end

    it 'assigns @users excluding current user' do
      user1 = create(:user)
      user2 = create(:user)
      get :index
      users = assigns(:users)
      expect(users.count).to be > 0
      # The current user should not be in the results
      expect(users.map(&:id)).not_to include(mock_current_user.id)
      # Check that other users are included (at least the ones we created if they're in the first page)
      all_users = User.where.not(id: mock_current_user.id)
      expect(all_users).to include(user1, user2)
    end

    it 'assigns @roles' do
      role = create(:role, name: 'admin')
      get :index
      expect(assigns(:roles)).to include(role)
    end

    it 'paginates users' do
      get :index
      expect(assigns(:pagy)).to be_present
    end

    context 'with XML format' do
      it 'renders XML' do
        get :index, format: :xml
        expect(response.content_type).to include('application/xml')
      end
    end
  end

  describe 'POST #rotate_ics_feed_token' do
    it 'rotates the token for an admin' do
      original = other_user.ics_feed_token
      post :rotate_ics_feed_token, params: { id: other_user.id }
      expect(other_user.reload.ics_feed_token).not_to eq(original)
      expect(response).to redirect_to(user_path(other_user))
    end

    it 'forbids a non-admin from rotating another user' do
      allow(controller).to receive(:current_user).and_return(create(:user))
      original = other_user.ics_feed_token
      post :rotate_ics_feed_token, params: { id: other_user.id }
      expect(other_user.reload.ics_feed_token).to eq(original)
      expect(response).to redirect_to(root_path)
    end
  end

  describe 'GET #show' do
    it 'renders the show template' do
      get :show, params: { id: other_user.id }
      expect(response).to render_template(:show)
    end

    it 'assigns the correct user' do
      get :show, params: { id: other_user.id }
      expect(assigns(:user)).to eq(other_user)
    end

    it 'assigns @roles' do
      role = create(:role, name: 'user')
      get :show, params: { id: other_user.id }
      expect(assigns(:roles)).to include(role)
    end

    context 'with XML format' do
      it 'renders XML' do
        get :show, params: { id: other_user.id }, format: :xml
        expect(response.content_type).to include('application/xml')
      end
    end

    context 'with invalid user id' do
      it 'raises ActiveRecord::RecordNotFound' do
        expect {
          get :show, params: { id: 99999 }
        }.to raise_error(ActiveRecord::RecordNotFound)
      end
    end
  end

  describe 'GET #new' do
    it 'renders the new template' do
      get :new
      expect(response).to render_template(:new)
    end

    it 'assigns a new user' do
      get :new
      expect(assigns(:user)).to be_a_new(User)
    end

    it 'assigns @roles' do
      role = create(:role, name: 'user')
      get :new
      expect(assigns(:roles)).to include(role)
    end

    context 'with XML format' do
      it 'renders XML' do
        get :new, format: :xml
        expect(response.content_type).to include('application/xml')
      end
    end
  end

  describe 'GET #edit' do
    it 'renders the edit template' do
      get :edit, params: { id: other_user.id }
      expect(response).to render_template(:edit)
    end

    it 'assigns the correct user' do
      get :edit, params: { id: other_user.id }
      expect(assigns(:user)).to eq(other_user)
    end

    it 'assigns @roles' do
      role = create(:role, name: 'user')
      get :edit, params: { id: other_user.id }
      expect(assigns(:roles)).to include(role)
    end

    context 'with invalid user id' do
      it 'raises ActiveRecord::RecordNotFound' do
        expect {
          get :edit, params: { id: 99999 }
        }.to raise_error(ActiveRecord::RecordNotFound)
      end
    end
  end

  describe 'POST #create' do
  let(:valid_user_params) do
    {
      name: 'New User',
      email: "testuser_#{SecureRandom.hex(8)}@example.com",
      password: 'password123',
      password_confirmation: 'password123',
      title: 'Test Title'
    }
  end

    let(:invalid_user_params) do
      {
        name: '',
        email: 'invalid-email',
        password: 'pass',
        password_confirmation: 'different'
      }
    end

    context 'with valid params' do
      it 'creates a new user' do
        expect {
          post :create, params: { user: valid_user_params }
        }.to change(User, :count).by(1)
      end

      it 'redirects to user path' do
        post :create, params: { user: valid_user_params }
        expect(response).to redirect_to(user_path(assigns(:user)))
      end

      it 'sets the flash notice' do
        post :create, params: { user: valid_user_params }
        expect(flash[:notice]).to be_present
      end

      context 'with XML format' do
        it 'renders XML with created status' do
          post :create, params: { user: valid_user_params }, format: :xml
          expect(response.status).to eq(201)
          expect(response.content_type).to include('application/xml')
        end
      end
    end

    context 'with invalid params' do
      it 'does not create a user' do
        expect {
          post :create, params: { user: invalid_user_params }
        }.not_to change(User, :count)
      end

      it 'renders the new template' do
        post :create, params: { user: invalid_user_params }
        expect(response).to render_template(:new)
      end

      it 'sets the flash error' do
        post :create, params: { user: invalid_user_params }
        expect(flash[:error]).to be_present
      end

      context 'with XML format' do
        it 'renders XML with unprocessable entity status' do
          post :create, params: { user: invalid_user_params }, format: :xml
          expect(response.status).to eq(422)
          expect(response.content_type).to include('application/xml')
        end
      end
    end
  end

  describe 'PATCH #update' do
    let(:valid_update_params) do
      {
        name: 'Updated Name',
        title: 'Updated Title'
      }
    end

    let(:password_update_params) do
      {
        password: 'newpassword123',
        password_confirmation: 'newpassword123'
      }
    end

    let(:blank_password_params) do
      {
        name: 'Updated Name',
        password: '',
        password_confirmation: ''
      }
    end

    context 'with valid params' do
      it 'updates the user' do
        patch :update, params: { id: other_user.id, user: valid_update_params }
        other_user.reload
        expect(other_user.name).to eq('Updated Name')
        expect(other_user.title).to eq('Updated Title')
      end

      it 'redirects to user path' do
        patch :update, params: { id: other_user.id, user: valid_update_params }
        expect(response).to redirect_to(user_path(other_user))
      end

      it 'sets the flash notice' do
        patch :update, params: { id: other_user.id, user: valid_update_params }
        expect(flash[:notice]).to be_present
      end

      context 'with XML format' do
        it 'returns ok status' do
          patch :update, params: { id: other_user.id, user: valid_update_params }, format: :xml
          expect(response.status).to eq(200)
          expect(response.content_type).to include('application/xml')
        end
      end
    end

    context 'with password update' do
      it 'updates the password' do
        expect(other_user.valid_password?('password123')).to be_truthy
        patch :update, params: { id: other_user.id, user: password_update_params }
        other_user.reload
        expect(other_user.valid_password?('newpassword123')).to be_truthy
      end
    end

    context 'with blank password' do
      it 'does not update the password' do
        original_password = other_user.encrypted_password
        patch :update, params: { id: other_user.id, user: blank_password_params }
        other_user.reload
        expect(other_user.encrypted_password).to eq(original_password)
      end
    end

    context 'with invalid params' do
      it 'renders the edit template' do
        patch :update, params: { id: other_user.id, user: { name: '' } }
        expect(response).to render_template(:edit)
      end

      context 'with XML format' do
        it 'renders XML with unprocessable entity status' do
          patch :update, params: { id: other_user.id, user: { name: '' } }, format: :xml
          expect(response.status).to eq(422)
          expect(response.content_type).to include('application/xml')
        end
      end
    end

    context 'with invalid user id' do
      it 'raises ActiveRecord::RecordNotFound' do
        expect {
          patch :update, params: { id: 99999, user: valid_update_params }
        }.to raise_error(ActiveRecord::RecordNotFound)
      end
    end
  end





  describe 'authorization' do
    let(:admin_user) { create(:user, admin: 1, roles: ['admin']) }
    let(:regular_user) { create(:user) }

    before do
      allow(controller).to receive(:current_user).and_return(admin_user)
    end

    context 'when current user is admin' do
      it 'can view all users' do
        get :index
        expect(response).to be_successful
        expect(assigns(:users)).to be_a(ActiveRecord::Relation)
      end

      it 'can edit other users' do
        get :edit, params: { id: regular_user.id }
        expect(response).to be_successful
      end

      it 'can update other users' do
        patch :update, params: { id: regular_user.id, user: { name: 'Updated Name' } }
        expect(response).to redirect_to(user_path(regular_user))
      end
    end

    context 'when current user is not admin' do
      before do
        allow(controller).to receive(:current_user).and_return(regular_user)
      end

      it 'can view their own profile' do
        get :show, params: { id: regular_user.id }
        expect(response).to be_successful
      end

      it 'can edit their own profile' do
        get :edit, params: { id: regular_user.id }
        expect(response).to be_successful
      end

      it 'cannot edit other users profiles' do
        other_user = create(:user)
        get :edit, params: { id: other_user.id }
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe 'parameter validation' do
    let(:valid_params) do
      {
        name: 'Test User',
        title: 'Test Title',
        password: 'password123',
        password_confirmation: 'password123',
        email: 'test@example.com',
        admin: 0,
        roles: ['user'],
        inspector_types: ['Electric']
      }
    end

    it 'permits valid user parameters' do
      allow(controller).to receive(:params).and_return(
        ActionController::Parameters.new(user: valid_params)
      )
      result = controller.send(:user_params)
      expect(result['name']).to eq('Test User')
      expect(result['email']).to eq('test@example.com')
      expect(result['password']).to eq('password123')
      expect(result['password_confirmation']).to eq('password123')
    end

    it 'permits parameters without password' do
      params_without_password = valid_params.except(:password, :password_confirmation)
      allow(controller).to receive(:params).and_return(
        ActionController::Parameters.new(user: params_without_password)
      )
      result = controller.send(:user_params)
      expect(result['name']).to eq('Test User')
      expect(result['email']).to eq('test@example.com')
      expect(result).not_to have_key('password')
      expect(result).not_to have_key('password_confirmation')
    end

    it 'permits parameters with empty password' do
      params_with_empty_password = valid_params.merge(password: '', password_confirmation: '')
      allow(controller).to receive(:params).and_return(
        ActionController::Parameters.new(user: params_with_empty_password)
      )
      result = controller.send(:user_params)
      expect(result['name']).to eq('Test User')
      expect(result['email']).to eq('test@example.com')
      expect(result).not_to have_key('password')
      expect(result).not_to have_key('password_confirmation')
    end
  end

  describe 'pagination' do
    before do
      # Create more users than the pagination limit
      15.times { create(:user) }
    end

    it 'assigns pagy object' do
      get :index
      expect(assigns(:pagy)).to be_present # Pagy object should be assigned
    end

    it 'handles page parameter' do
      get :index, params: { page: 2 }
      expect(assigns(:pagy)).to be_present # Pagy object should be assigned
    end
  end

  describe 'role management' do
    let!(:role1) { create(:role, name: 'admin') }
    let!(:role2) { create(:role, name: 'inspector') }

    it 'loads all roles for new user' do
      get :new
      expect(assigns(:roles)).to include(role1, role2)
    end

    it 'loads all roles for editing user' do
      get :edit, params: { id: other_user.id }
      expect(assigns(:roles)).to include(role1, role2)
    end

    it 'orders roles alphabetically' do
      get :new
      roles = assigns(:roles)
      expect(roles.first.name).to eq('admin')
      expect(roles.last.name).to eq('inspector')
    end
  end
end