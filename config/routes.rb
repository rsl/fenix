Rails.application.routes.draw do
  # GoodJob dashboard, day one — "is anything actually running?" for free.
  mount GoodJob::Engine => "jobs"

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check

  root "home#show"
end
