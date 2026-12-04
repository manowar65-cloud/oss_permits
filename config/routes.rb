# config/routes.rb
Rails.application.routes.draw do
  # Settings routes for fee management
  namespace :settings do
    resources :violation_fees
    resources :reinspection_fees
    resources :certificate_fees
    resources :licenseclasses
  end

   # Devise routes
  devise_for :users, controllers: { registrations: 'registrations' }
  devise_for :contractors, singular: :contractor, controllers: {
    sessions: 'contractors/sessions',
    registrations: 'contractors/registrations',
    passwords: 'contractors/passwords'
   }, path: 'contractor', path_names: {
     sign_in: 'login',
     sign_out: 'logout',
     sign_up: 'register',
     password: 'password'
   }

  # Custom unauthenticated route - redirect to login
  get '/unauthenticated', to: redirect('/users/sign_in')
  get "up" => "rails/health#show", as: :rails_health_check





  resources :users, only: [:index, :show, :new, :edit, :update] do
    member do
      post :rotate_ics_feed_token
    end
  end
  # Custom route for admin user creation to avoid conflicts
  post '/admin/users', to: 'users#create', as: :admin_users

# Root route - points to main dashboard with permit status boxes
root "today#index"

# Remove the sessions#root route since root now goes directly to dashboard
# get '/', to: 'sessions#root'  # This is now handled by root route above

# Admin account page
get '/admin_account', to: 'admin#account', as: :admin_account

# User preferences page
get '/preferences', to: 'preferences#show', as: :preferences
patch '/preferences', to: 'preferences#update'

# Login landing page
get '/login', to: 'sessions#landing', as: :login

  # Today controller routes
  get '/today', to: 'today#today', as: :today

   # User and dashboard
   get '/dashboard/index', to: 'dashboard#index', as: :dashboard_index
   get '/contractor/dashboard', to: 'contractor_dashboard#index', as: :contractor_dashboard
   get '/contractor/permits', to: 'contractor_dashboard#permits', as: :contractor_permits
   get '/contractor/account', to: 'contractor_accounts#edit', as: :contractor_account
   patch '/contractor/account', to: 'contractor_accounts#update'
  #get "/user", to: "dashboard#index", as: :user_admin
  

  # Token authentications (if needed)
  resources :token_authentications, only: [:create, :destroy]

  # Permits
  get "/permits/licensenumber1_update", to: "permits#licensenumber1_update"
  get "/permits/licensenumber2_update", to: "permits#licensenumber2_update"
  get "/permits/contractor_update", to: "permits#contractor_update"
  get "/permits/contractor_update2", to: "permits#contractor_update2"
  get "/permits/contractor_update3", to: "permits#contractor_update3"
  get "/permits/hic_update", to: "permits#hic_update"
  get "/permits/architect_update", to: "permits#architect_update"
  get "/permits/general_update", to: "permits#general_update"
  get "/permits/engineer_one_update", to: "permits#engineer_one_update"
  get "/permits/engineer_two_update", to: "permits#engineer_two_update"
  get "/permits/engineer_three_update", to: "permits#engineer_three_update"
  get "/permits/engineer_four_update", to: "permits#engineer_four_update"
  get "/permits/engineer_five_update", to: "permits#engineer_five_update"
  get "/permits/engineer_six_update", to: "permits#engineer_six_update"

  resources :permits do
    collection do
      # Other collection routes
    end
    member do
      get :receipt
      get :plumbing_receipt
      get :plumbing_application
      get :gas_application
      get :application
      get :permit
      get :export
      get :download
      get :architect_update
      get :hic_update
      get :contractor_update
      get :contractor_update2
      get :contractor_update3
      get :general_update
      get :engineer_one_update
      get :engineer_two_update
      get :engineer_three_update
      get :engineer_four_update
      get :engineer_five_update
      get :electric_application
      get :electric_receipt
      get :building_permit
      get :building_application
      get :building_receipt
      get :engineer_six_update
      # Workflow routes
      get :workflow_history
      get :change_status
      patch :update_status
      get :reopen
    end
  end
  get "/electrics", to: redirect("/permits")
  get "/buildings", to: redirect("/permits")
  get "/plumbings", to: redirect("/permits")

  # Workflow Management
  get '/workflows/dashboard', to: 'workflows#dashboard', as: :workflow_dashboard
  get '/workflows/:record_type/:id', to: 'workflows#show', as: :workflow
  patch '/workflows/:record_type/:id', to: 'workflows#update'
  get '/workflows/:record_type/:id/transitions', to: 'workflows#available_transitions', as: :workflow_transitions
  patch '/workflows/bulk_update', to: 'workflows#bulk_update', as: :bulk_workflow_update

  # Inspections
  resources :inspections do
    collection do
      get :index
      get :feed
      get :today
      get :weekly
      get :export_event
      get :calendar
      get :get_inspections
      get :send_service_request
    end
  end
  post "/inspections/:id", to: "inspections#show", as: :inspection_post
  get "/inspections/delete", to: "inspections#destroy", as: :delete_inspection

  # Assessors (parcels). Index still links to /assessors/edit/:account.
  get "/assessors/edit/:id", to: "assessors#edit", as: :legacy_edit_assessor, constraints: { id: /[^\/]+/ }
  resources :assessors, only: [:index, :show, :new, :edit, :create, :update, :destroy] do
    get :admin, on: :collection
  end

  # Contractors
  resources :contractors, only: [:index, :new, :edit, :show, :update, :create, :destroy] do
    collection do
      get :lookup
    end
  end
 
  # App settings
  resources :appsettings, only: [:edit, :update]

  # Payments
  resources :payments, only: [:index, :show, :new, :create] do
    member do
      get :receipt
      post :confirm_mock
    end
    collection do
      post :webhook
      get :lookup
      post :record_payment
    end
  end

  # Reports
  resources :reports, only: [:index] do
    collection do
      get :search_by
      get :permit_fee
      get :due_ci_report
      get :ci_letters
      get :ci_envelopes
      get :expired_co_report
      post :enter_payment
      get :daily_receipts
      post :daily_receipts
      post :enter_misc_receipt
      post :due_ci_report
      post :ci_letters
      post :ci_envelopes
      post :expired_co_report
    end
  end

  # COFOs
  resources :cofos do
    member do
      get :certificate
      get :receipt
    end
  end 
  
 
  # Documents
  resources :documents do
    collection do
      get :view_doc
      get :body
      get :print_envelope
      get :print_document
    end
  end

  # Document Types
  resources :doctypes, only: [:index, :new, :create, :edit, :show, :update, :destroy]

  # Certificate Inspections
  resources :certinspections, only: [:index, :new, :create, :edit, :update, :destroy, :show] do
    collection do
      post :renew_due
    end
    member do
      get :certificate
      get :receipt
      post :deactivate
      post :reactivate
    end
  end
   
  # Tickets
  resources :tickets, only: [:index, :new, :create, :edit, :show, :update, :destroy] do
    collection do
      get :view_doc
      get :user_list
    end
  end

  # Attachments
  resources :attachments do
    collection do
      get :new
      get :edit
      get :show
      get :destroy
    end
  end
  
  # Misc Receipts
  resources :miscreceipts, only: [:index]

  
end