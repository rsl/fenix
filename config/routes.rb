Rails.application.routes.draw do
  # GoodJob dashboard, day one — "is anything actually running?" for free.
  mount GoodJob::Engine => "jobs"

  # The workspace: the mode's own path, form + run rail. The bare root
  # redirects — the mode name is the address, not "/".
  get "t2i" => "home#show", as: :t2i
  root "home#redirect_to_workspace"

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check

  # Runs: creation is per mode (each mode's form controller maps its own
  # spec); the show surface is mode-agnostic — the record knows its type.
  # The mode's own path carries both verbs: POST creates a run, PATCH
  # saves the unsubmitted draft. The reset sibling clears the mode's
  # draft — the form falls back to the spec's per-mode defaults.
  post "runs/t2i" => "runs/t2i#create"
  patch "runs/t2i" => "runs/t2i#draft"
  post "runs/t2i/reset" => "runs/t2i#reset"
  get "runs/rail" => "runs#rail"
  get "runs/:id/lightbox" => "runs#lightbox"
  get "runs/:id" => "runs#show", as: :run
end
