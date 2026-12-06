source "https://rubygems.org"

# Runtime dependencies (Rails included) live only in thecore_ui_commons.gemspec (thecore ADR 0012):
# the Dummy app (test/dummy) declares only this ATOM, so a missing one shows up as a gemspec bug.
gemspec

# Dev/test only. The suite runs on PostgreSQL, never SQLite, and never on a real Redis.
gem "pg", "~> 1.1"
# Rails' test runner breaks on minitest 6.
gem "minitest", "~> 5.25"
# JUnit XML report in CI (test/support/junit_report.rb, only when JUNIT_REPORT_DIR is set).
gem "minitest-reporters", "~> 1.8"

# Host contract the Dummy app stands in for (docs/BEHAVIOUR_INVENTORY.md, Optional integrations):
# the host's asset pipeline. config/initializers/assets.rb configures config.assets unguarded and
# the sign-in layout links SCSS (app/assets/stylesheets/devise), which the hosts compile with
# Sprockets + sassc-rails (they run Sprockets for RailsAdmin).
gem "sprockets-rails", "~> 3.5"
gem "sassc-rails", "~> 2.1"
