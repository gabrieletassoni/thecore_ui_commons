require "test_helper"
require "open3"

# What loading the gem does to the host (docs/BEHAVIOUR_INVENTORY.md, seam "Engine wiring and dependencies").
class EngineWiringTest < ActiveSupport::TestCase
  test "UIC-063 the charts helper extension point" do
    assert_includes ActionView::Base.ancestors, Helpers::ChartsHelper
    assert_empty Helpers::ChartsHelper.instance_methods(false)
    assert ActionView::Base.method_defined?(:area_chart), "rails_charts' helpers are in every view"
  end

  test "UIC-065 passwords are filtered from logs" do
    filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)

    assert_equal({ "password" => "[FILTERED]", "user" => { "password" => "[FILTERED]" } },
                 filter.filter("password" => "s3cret", "user" => { "password" => "s3cret" }))
  end

  test "UIC-063 nothing else is added: no ability, no migration path, no boot output" do
    refute defined?(Abilities::ThecoreUiCommons)
    gem_migrations = File.expand_path("../db/migrate", __dir__)
    refute_includes Rails.application.paths["db/migrate"].to_a, gem_migrations

    dummy = File.expand_path("dummy", __dir__)
    output, status = Open3.capture2e({ "RAILS_ENV" => "test", "JUNIT_REPORT_DIR" => nil }, "bin/rails", "runner", "print :booted", chdir: dummy)
    assert status.success?, output
    assert_equal "booted", output.strip
  end
end
