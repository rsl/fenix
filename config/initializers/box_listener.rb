# The box listener is one long-lived relay per box — a daemon thread in
# the jobs process (reloading off, so to_prepare runs once there). It
# lives and dies with the jobs process, so there is no orphaned-job state
# to guard against. Initializers cannot reference autoloadable constants
# — wrap in to_prepare. The web process must not run the listener.
Rails.application.config.to_prepare do
  next unless ENV['FENIX_JOBS']

  Comfy::BoxListener.start
end
