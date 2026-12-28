Rails.application.routes.draw do
  # GoodJob dashboard, day one — "is anything actually running?" for free.
  mount GoodJob::Engine => "jobs"

  # Runs live under their mode's namespace — one collection (the rail's
  # reload target, and the form's POST/PATCH verbs beside it), one member,
  # the embed as a format of the member, not a second route. The bare /t2i
  # is the mode's compose view (t2i/runs#new).
  get "t2i" => "t2i/runs#new", as: :t2i

  namespace :t2i do
    get "runs" => "runs#index", as: "runs"
    post "runs" => "runs#create"
    patch "runs" => "runs#draft"
    post "runs/reset" => "runs#reset"
    post "runs/resume" => "runs#resume"
    post "runs/clear" => "runs#clear"
    get "runs/:id" => "runs#show", as: :run
    get "loras/picker" => "loras#picker", as: :loras_picker
    get "loras/preview" => "loras#preview", as: :loras_preview
  end

  # The diffusion catalog and its wizard: families are edited in place
  # (name), models register from scanned files, edit, and retire as
  # tombstones. Scan drops the discovery cache so the next read refetches.
  resources :families, only: %i[index show edit update]
  resources :models, only: %i[index create edit update] do
    collection { post :scan }
    member { post :retire }
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check

  # The root redirects — the mode name is the address, not "/".
  root to: redirect("/t2i")
end
