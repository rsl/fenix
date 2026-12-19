require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_mailbox/engine"
require "action_text/engine"
require "action_view/railtie"
require "action_cable/engine"
# require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Fenix
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    # Don't generate system test files.
    config.generators.system_tests = nil

    # GoodJob everywhere: the web process only enqueues — dispatch runs in
    # the dedicated jobs process (bin/good_job, GOOD_JOB_QUEUES=runs in
    # bin/dev). Async's in-process execution would violate that boundary.
    config.active_job.queue_adapter = :good_job

    # Active Storage: output PNGs need no blob analysis (the rail's variant
    # path sizes images itself), and AnalyzeJob would land on ActiveJob's
    # default queue — the jobs process claims only `runs`. No analyzers, and
    # purge jobs ride the runs queue so purges actually execute.
    config.active_storage.analyzers = []
    config.active_storage.queues.purge = :runs
  end
end
