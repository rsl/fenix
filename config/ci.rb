# Run using bin/ci

CI.run do
  step "Setup", "bin/setup --skip-server"

  step "Style: Ruby", "bin/rubocop"
  step "Smells: Ruby", "bundle exec reek --force-exclusion"
  step "Tests", "bundle exec rspec"
end
