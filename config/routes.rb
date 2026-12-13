Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  scope :dumpster, module: :admin do
    get "", to: "dashboard#index", as: :admin_root
    get "login", to: "sessions#new", as: :admin_login
    post "login", to: "sessions#create", as: nil
    delete "logout", to: "sessions#destroy", as: :admin_logout
    get "plants", to: "plants#index", as: :admin_plants
    post "plants", to: "plants#create"
    get "plants/:id/edit", to: "plants#edit", as: :edit_admin_plant
    patch "plants/:id", to: "plants#update", as: :admin_plant
    delete "plants/:id", to: "plants#destroy"
    get "plots", to: "plots#index", as: :admin_plots
    get "plots/new", to: "plots#new", as: :new_admin_plot
    post "plots", to: "plots#create", as: :create_admin_plot
    get "plots/:id/edit", to: "plots#edit", as: :edit_admin_plot
    patch "plots/:id", to: "plots#update", as: :admin_plot
    delete "plots/:id", to: "plots#destroy"
    post "plots/:plot_id/photos", to: "photos#create", as: :admin_plot_photos
    patch "photos/:id", to: "photos#update", as: :admin_photo
    delete "photos/:id", to: "photos#destroy"
    get "tasks", to: "tasks#index", as: :admin_tasks
    get "tasks/new", to: "tasks#new", as: :new_admin_task
    post "tasks", to: "tasks#create", as: :create_admin_task
    get "tasks/:id/edit", to: "tasks#edit", as: :edit_admin_task
    patch "tasks/:id", to: "tasks#update", as: :admin_task
    post "tasks/bulk", to: "tasks#bulk_update", as: :bulk_admin_tasks
    delete "tasks/:id", to: "tasks#destroy"
    get "tools", to: "tools#index", as: :admin_tools
    post "tools", to: "tools#create"
    get "tools/:id/edit", to: "tools#edit", as: :edit_admin_tool
    patch "tools/:id", to: "tools#update", as: :admin_tool
    delete "tools/:id", to: "tools#destroy"
    get "users", to: "users#index", as: :admin_users
    get "users/:id", to: "users#show", as: :admin_user
    patch "users/:id", to: "users#update"
    post "users/:id/send_confirmation", to: "users#send_confirmation", as: :send_confirmation_admin_user
    get "inventory", to: "inventory#index", as: :admin_inventory
    post "inventory", to: "inventory#create"
    get "inventory/:id/edit", to: "inventory#edit", as: :edit_admin_inventory_item
    patch "inventory/:id", to: "inventory#update", as: :admin_inventory_item
    delete "inventory/:id", to: "inventory#destroy"
  end

  get "signup", to: "registrations#new", as: :signup
  post "signup", to: "registrations#create"
  get "login", to: "sessions#new", as: :login
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy", as: :logout
  get "password/reset", to: "password_resets#new", as: :new_password_reset
  post "password/reset", to: "password_resets#create", as: :password_resets
  get "password/reset/:token", to: "password_resets#edit", as: :edit_password_reset
  patch "password/reset/:token", to: "password_resets#update", as: :password_reset
  get "confirm-email/:token", to: "email_confirmations#show", as: :confirm_email
  post "confirm-email", to: "email_confirmations#create", as: :resend_email_confirmation
  get "profile", to: "profiles#edit", as: :profile
  patch "profile", to: "profiles#update"
  get "tasks", to: "user_tasks#index", as: :user_tasks
  get "tasks/tools", to: "user_tasks#tools", as: :user_tasks_tools
  get "tasks/:id/complete", to: "user_tasks#complete", as: :complete_user_task
  post "tasks/:id/complete", to: "user_tasks#submit_completion"

  get "plots/:slug", to: "plots#show", as: :plot
  get "old", to: "pages#old"
  root "pages#home"
end
