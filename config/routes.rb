Rails.application.routes.draw do
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check

  root "marketing/pages#home"
  get "get-started", to: "marketing/pages#get_started", as: :get_started
  get "request-demo", to: "marketing/pages#request_demo", as: :request_demo
  post "enquiries", to: "marketing/enquiries#create", as: :marketing_enquiries
  get "thank-you", to: "marketing/enquiries#thank_you", as: :thank_you

  constraints ->(_req) { DesignStudio.enabled? } do
    get "design-studio", to: "design_studio#show", as: :design_studio
    get "design-studio/:section", to: "design_studio#show", as: :design_studio_section

    namespace :design_studio do
      resource :demo_table, only: :show, controller: "demo_tables"
      get "demo_options", to: "demo_options#index"
    end
  end
end
