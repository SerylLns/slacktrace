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
      patch :snooze
    end
  end

  post "slack/events", to: "slack_events#create"

  get  "invitations/:token",  to: "invitations#show",   as: :accept_invitation
  patch "invitations/:token", to: "invitations#update"

  namespace :admin do
    root "dashboard#show"
    resource :settings, only: [:update]
    resource :tagger, only: [:update] do
      post :test, on: :collection
    end
    resources :invitations, only: [:create, :destroy] do
      member { patch :resend }
    end
  end

  resources :attachments, only: [:show]

  get "up" => "rails/health#show", as: :rails_health_check
end
