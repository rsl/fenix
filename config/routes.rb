Rails.application.routes.draw do
  # GoodJob dashboard, day one — "is anything actually running?" for free.
  mount GoodJob::Engine => "jobs"

  # Runs live under their mode's namespace — one collection (the rail's
  # reload target, and the form's POST/PATCH verbs beside it), one member,
  # the embed as a format of the member, not a second route. The bare /t2i
  # is the mode's compose view (t2i/runs#new); the root redirects — the
  # mode name is the address, not "/".
  get "t2i" => "t2i/runs#new", as: :t2i
  root to: redirect("/t2i")

  namespace :t2i do
    get "runs" => "runs#index", as: "runs"
    post "runs" => "runs#create"
    patch "runs" => "runs#draft"
    post "runs/reset" => "runs#reset"
    get "runs/:id" => "runs#show", as: :run
  end

  # Addresses from before the namespacing — two redirect shims, deletable
  # once the bookmarks drain.
  get "runs/rail", to: redirect("/t2i/runs")
  get "runs/:id", to: redirect { |path_params, _request| "/t2i/runs/#{ path_params[:id] }" }

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check
end
