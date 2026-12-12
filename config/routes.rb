Rails.application.routes.draw do
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check
  get "ready" => "health/readiness#show", as: :readiness_check

  namespace :api do
    namespace :v1 do
      get "ping", to: "ping#show"
    end
  end

  root "marketing/pages#home"
  get "get-started", to: "marketing/pages#get_started", as: :get_started
  get "request-demo", to: "marketing/pages#request_demo", as: :request_demo
  post "enquiries", to: "marketing/enquiries#create", as: :marketing_enquiries
  get "thank-you", to: "marketing/enquiries#thank_you", as: :thank_you

  get "sign-in", to: "sessions#new", as: :sign_in
  post "sign-in", to: "sessions#create"
  delete "sign-out", to: "sessions#destroy", as: :sign_out

  get "register", to: "registrations#new", as: :register
  post "register", to: "registrations#create"

  resource :otp_verification, only: %i[show create], path: "verify", controller: "otp_verifications" do
    post :resend
  end

  resource :onboarding, only: %i[show update], controller: "onboarding"
  resource :workspace, only: :show, controller: "workspace"
  resource :institutional_context, only: %i[show update], controller: "institutional_contexts"
  resource :account_recovery, only: :show, controller: "account_recoveries"

  get "invitations/:token", to: "invitations#show", as: :invitation
  post "invitations/:token/start", to: "invitations#start", as: :start_invitation

  namespace :webhooks do
    post "communications/arkesel", to: "communications#arkesel"
    post "commercial/payments", to: "commercial_payments#create"
  end

  namespace :platform do
    namespace :commercial do
      root to: "dashboard#show"
      resources :price_books, only: %i[index show] do
        collection do
          post :load_ghana_draft
        end
        member do
          post :publish
        end
      end
    end
  end

  namespace :workspace do
    resource :organisation, only: %i[show update]
    resources :schools, only: %i[index show new create edit update] do
      member do
        post :logo
      end
    end
    resources :campuses, only: %i[index show new create edit update]
    resource :team, only: %i[show], controller: "team" do
      get "members/:id", to: "team#member", as: :member
    end
    resources :memberships, only: [] do
      member do
        post :suspend
        post :restore
      end
    end
    resources :invitations, only: %i[index new create] do
      member do
        post :revoke
        post :resend
      end
    end
    resources :solutions, only: %i[index show] do
      member do
        post :toggle_interest
        post :quote
      end
    end
    namespace :finance do
      root to: "foundation#show"
      post :setup, to: "foundation#setup"
      post :accounts, to: "foundation#create_account"
      patch "accounts/:id", to: "foundation#account_status", as: :account
      post :treasury_accounts, to: "foundation#create_treasury_account"
      patch "treasury_accounts/:id", to: "foundation#archive_treasury_account", as: :treasury_account
      post :periods, to: "foundation#create_period"
      resources :requests, only: %i[index show new create edit update] do
        member do
          post :transition
          post :verify_identity
          get :evidence
        end
      end
    end
    namespace :billing do
      resources :subscriptions, only: %i[index show] do
        member { post :schedule_cancellation }
      end
      resources :quotes, only: %i[show create]
      resources :checkouts, only: %i[create]
      resources :invoices, only: %i[index show]
    end
    resources :notifications, only: %i[index] do
      collection do
        post :mark_all_read
      end
      member do
        post :mark_read
      end
    end
    resources :communications, only: %i[index show]
    resources :tasks, only: %i[index show]

    # ED2-04F–G / H2 shared institutional records
    resources :academic_years do
      member { post :activate }
      resources :academic_periods, only: %i[new create edit update], shallow: true do
        member do
          post :mark_current
          post :complete
          post :archive
        end
      end
    end
    resources :education_levels, only: %i[index] do
      collection do
        post :seed
        post :configure
        post :create_custom
      end
      member { post :archive }
    end
    resources :class_sections do
      collection do
        get :bulk
        post :bulk_create
        get :export
      end
      member do
        match :assign_wizard, via: %i[get patch]
        post :assign_wizard_confirm
      end
    end
    resources :subjects do
      collection do
        get :curriculum
        post :curriculum_create
        get :export
      end
      member do
        post :offer
        post :assign
      end
    end

    resources :students do
      collection do
        match :register, via: %i[get patch]
        post :register_complete
        get :export
        post :import
        get :guardian_search
      end
      member do
        post :enrol
        post :change_class
        post :transfer_campus
        post :withdraw_enrolment
        post :complete_enrolment
        post :link_guardian
        patch :guardian_relationship
        post :archive_guardian_relationship
      end
    end
    resources :guardians, only: %i[index show new create edit update] do
      member do
        post :link_student
        patch :student_relationship
        post :archive_student_relationship
      end
    end
    resources :staff_members do
      collection do
        get :export
        post :import
      end
      member { post :invite }
      member { post :assign }
    end

    namespace :teaching do
      resources :classes, only: %i[index]
      resources :subjects, only: %i[index]
      resources :students, only: %i[index]
      resource :profile, only: %i[show update], controller: "profiles"
    end

    # ED2-07S School week / Daily schedules (free Core) — R1 visual workspace
    namespace :school_week do
      root to: "overview#show"
      resources :schedules, only: %i[new create], controller: "schedules" do
        collection do
          post :preview
        end
      end
      post :resume_draft, to: "schedules#resume_draft"
      post :discard_draft, to: "schedules#discard_draft"
      resources :routines, only: %i[show edit update destroy] do
        member do
          post :archive
          post :copy
          post :confirm
          post :preview
          post :exception
          post :discard
        end
      end
      # Questionnaire retained for draft recovery conversion only
      resource :setup, only: %i[show create update], controller: "setup" do
        member do
          post :back
          post :preview
          post :confirm
          post :exit
          get :edit_answer
        end
      end
    end

    namespace :timetable do
      root to: "overview#show"
      resources :calendars do
        member do
          post :validate_configuration
          post :snapshot
        end
        resources :time_slots, only: %i[index new create edit update destroy]
        resources :lesson_requirements, only: %i[index new create edit update destroy] do
          collection do
            get :bulk
            post :bulk_preview
            post :bulk_confirm
          end
        end
        resources :teacher_availabilities, only: %i[index new create edit update destroy]
        resources :constraint_rules, only: %i[index create update destroy]
      end
      resources :rooms, only: %i[index new create edit update destroy]
    end
  end

  namespace :family do
    root to: "home#show"
    resources :children, only: %i[index show]
  end


  get "solutions", to: "marketing/solutions#index", as: :solutions
  get "solutions/:slug", to: "marketing/solutions#show", as: :solution,
      constraints: { slug: /finance|timetable|academics|connect|admissions|attendance/ }

  get "products", to: "marketing/products#index", as: :products
  get "products/:slug", to: "marketing/products#show", as: :product,
      constraints: { slug: /edusentrix|konect|learn/ }

  get "for-schools", to: "marketing/pages#for_schools", as: :for_schools
  get "about", to: "marketing/pages#about", as: :about

  get "sitemap.xml", to: "marketing/sitemaps#show", as: :sitemap

  # Protected institutional downloads — authorization required; not default AS blob routes.
  get "institutional-files/:id", to: "institutional_files#show", as: :institutional_file

  constraints ->(_req) { DesignStudio.enabled? } do
    get "design-studio", to: "design_studio#show", as: :design_studio
    get "design-studio/:section", to: "design_studio#show", as: :design_studio_section

    namespace :design_studio do
      resource :demo_table, only: :show, controller: "demo_tables"
      get "demo_options", to: "demo_options#index"
    end
  end

  # Dev Lab: development testing portal. Explicit opt-in only; never production/staging.
  constraints ->(_req) { DevLab.enabled? } do
    get "dev-lab", to: "dev_lab#show", as: :dev_lab
    get "dev-lab/:section", to: "dev_lab#show", as: :dev_lab_section,
        constraints: { section: /overview|institutions|personas|permissions|events|jobs|tasks|audit|notifications|storage|diagnostics|roadmap|deliveries/ }
    post "dev-lab/demo/:demo_action", to: "dev_lab#demo", as: :dev_lab_demo,
         constraints: { demo_action: /create_event|process_job|report_task_progress|simulate_job_failure|create_audit|create_notification|validate_file_access|test_realtime/ }
    post "dev-lab/persona-sessions", to: "dev_lab/persona_sessions#create", as: :dev_lab_persona_sessions
    delete "dev-lab/persona-sessions", to: "dev_lab/persona_sessions#destroy"
  end
end
