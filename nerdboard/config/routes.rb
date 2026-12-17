Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  post "/login", to: "sessions#create"
  post "/login/verify", to: "sessions#verify"
  delete "/logout", to: "sessions#destroy"
  get "/me", to: "users#me"
  get "/projects", to: "projects#index"
end
