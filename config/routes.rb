Rails.application.routes.draw do
  resource :session
  resource :registration, only: [ :new, :create ]
  resources :passwords, param: :token

  resources :posts do
    resources :comments, only: [ :create, :destroy ]
    # Phase 2 で追加: 投稿の公開/非公開を RESTful に表現
    resource :publication, only: [ :create, :destroy ], module: :posts
  end

  get "up" => "rails/health#show", as: :rails_health_check

  root "posts#index"
end
