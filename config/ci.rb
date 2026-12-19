# Run using bin/ci

CI.run do
  step "Setup", "bin/setup --skip-server"

  step "Quality", "bin/quality"
  step "Tests", "bundle exec rspec"
end
