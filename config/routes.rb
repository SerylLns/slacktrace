Rails.application.routes.draw do
  root "dashboard#show"

  get "login", to: "sessions#new"
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy"

  resources :tickets, only: [:index, :show] do
    collection do
      get :search
      get :board
    end
    member do
      patch :resolve
      patch :assign
      patch :delegate
      patch :reopen
      patch :pending_info
      post  :reply
      patch :update_tags
      patch :update_priority
    end
  end

  post "slack/events", to: "slack_events#create"

  namespace :admin do
    resource :settings, only: [:edit, :update]
    resource :tagger, only: [:edit, :update] do
      post :test, on: :collection
    end
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
