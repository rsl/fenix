Rails.application.routes.draw do
  # GoodJob dashboard, day one — "is anything actually running?" for free.
  mount GoodJob::Engine => "jobs"

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check

  root "home#show"

  # Runs: creation is per mode (each mode's controller maps its own form
  # spec); the show surface is mode-agnostic — the record knows its type.
  post "runs/t2i" => "runs/t2i#create"
  get "runs/:id" => "runs#show", as: :run
end
