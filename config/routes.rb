Rails.application.routes.draw do
  get "albums/index"
  devise_for :users, controllers: {
    passwords: "users/passwords"
  }
  root "top#index"

  # アルバムとレコードのネストしたルーティング
  resources :albums do
    resources :records
    resources :album_records, only: %i[new create edit update destroy]
  end

  resources :tags, only: [:create]

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/*
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest

  # Defines the root path route ("/")
  # root "top#index"

  if Rails.env.development?
    mount LetterOpenerWeb::Engine, at: "/letter_opener"
  end
end
