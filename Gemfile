source 'https://rubygems.org'

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem 'rails', '~> 8.1.4', '>= 8.1.4.1'
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem 'propshaft'
# Use postgresql as the database for Active Record
gem 'pg', '~> 1.1'
# Use the Puma web server [https://github.com/puma/puma]
gem 'puma', '>= 5.0'
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem 'importmap-rails'
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem 'turbo-rails'
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem 'stimulus-rails'
# Use Tailwind CSS [https://github.com/rails/tailwindcss-rails]
gem 'tailwindcss-rails'
# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem 'jbuilder'
# Use the database-backed adapters for Rails.cache and Action Cable
gem 'solid_cable'
gem 'solid_cache'
# The box's /ws websocket client — executed events for the box listener.
gem 'websocket-client-simple'
# Background jobs off Postgres — GoodJob runs in its own process
# (`bin/good_job`, started by `bin/dev`); the web process only enqueues.
gem 'good_job'
# All-Ruby views — the component kit is the only way to build surfaces.
gem 'phlex-rails'
# Reduces boot times through caching; required in config/boot.rb
gem 'bootsnap', require: false
# Deploy this application anywhere as a Docker container [https://kamal-deploy.org]
gem 'kamal', require: false
# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem 'thruster', require: false
# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
gem 'image_processing', '~> 2.3'
# The variant processor for image_processing 2.x — its processor gems
# became soft dependencies in 2.0, and libvips is the fast path.
gem 'ruby-vips', require: false

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem 'debug', platforms: %i[mri windows], require: 'debug/prelude'

  # RSpec is the test framework from birth — CI's spec leg exists day one.
  gem 'rspec-rails'

  # The feature tier: rack_test-driven system specs over the real pages.
  gem 'capybara'

  # The js: true feature specs drive real Chrome over CDP (cuprite on ferrum).
  gem 'cuprite'
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem 'web-console'

  # Style gates: RuboCop on the vendored Fractured Atlas config, plus Reek.
  gem 'reek', require: false
  gem 'rubocop-rails', require: false

  # Git hooks gate staged files (rubocop + reek) at every commit.
  gem 'lefthook', require: false
end
