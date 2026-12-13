Rails.application.routes.draw do
  # GoodJob dashboard, day one — "is anything actually running?" for free.
  mount GoodJob::Engine => "jobs"

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check

  root "home#show"

  # Runs: creation is per mode (each mode's form controller maps its own
  # spec); the show surface is mode-agnostic — the record knows its type.
  # The mode's own path carries both verbs: POST creates a run, PATCH
  # saves the unsubmitted draft. The reset sibling clears the mode's
  # draft — the form falls back to the spec's per-mode defaults.
  post "runs/t2i" => "runs/t2i#create"
  patch "runs/t2i" => "runs/t2i#draft"
  post "runs/t2i/reset" => "runs/t2i#reset"
  get "runs/:id" => "runs#show", as: :run
end
