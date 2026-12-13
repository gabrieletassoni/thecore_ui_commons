require "test_helper"
require "minitest/mock"

# Version Discovery (docs/BEHAVIOUR_INVENTORY.md, seam "Swagger version discovery and Swagger UI page").
class ThecoreUiCommonsTest < ActiveSupport::TestCase
  FakePath = Struct.new(:spec) { def to_s = spec }
  FakeRoute = Struct.new(:path)

  def routes(*paths) = paths.map { |p| FakeRoute.new(FakePath.new(p)) }

  teardown { ThecoreUiCommons.swagger_api_versions = nil }

  test "it has a version number" do
    assert ThecoreUiCommons::VERSION
  end

  test "UIC-001 version discovery reads the host's routes" do
    paths = %w[
      /api/v2/info/swagger(.:format)
      /api/v3/info/swagger(.:format)
      /api/v2/users(.:format)
      /info/swagger/v2(.:format)
    ]
    found = ThecoreUiCommons.scan_swagger_routes(routes(*paths))

    assert_equal %w[v2 v3], found
  end

  test "UIC-002 versions sort by number" do
    paths = %w[
      /api/v10/info/swagger(.:format)
      /api/v2/info/swagger(.:format)
      /api/v9/info/swagger(.:format)
    ]
    found = ThecoreUiCommons.scan_swagger_routes(routes(*paths))

    assert_equal %w[v2 v9 v10], found
  end

  test "UIC-003 only paths ending in /api/vN/info/swagger count, one entry per version number" do
    paths = %w[
      /api/v2/info/swagger(.:format)
      /api/v2/info/swagger.json
      /x/api/v1/info/swagger_other
      /api/vx/info/swagger
      /api/v1/info/swagger
      /api/v01/info/swagger
      /backend/api/v3/info/swagger
    ]
    found = ThecoreUiCommons.scan_swagger_routes(routes(*paths))

    assert_equal %w[v1 v2 v3], found
  end

  test "UIC-004 no swagger route gives an empty list" do
    assert_equal [], ThecoreUiCommons.swagger_api_versions
  end

  test "UIC-004 the scan runs once and is memoised until the routes are loaded again" do
    calls = 0
    counting = lambda { |_r|
      calls += 1
      []
    }
    ThecoreUiCommons.stub(:scan_swagger_routes, counting) do
      ThecoreUiCommons.reset_swagger_api_versions!
      3.times { ThecoreUiCommons.swagger_api_versions }
      assert_equal 1, calls

      # What Rails runs after the routes are loaded again (a code reload in development).
      ActiveSupport.run_load_hooks(:after_routes_loaded, Rails.application)
      ThecoreUiCommons.swagger_api_versions
      assert_equal 2, calls
    end
  end

  test "UIC-004 a set list overrides the scan until it is set back to nil" do
    ThecoreUiCommons.swagger_api_versions = %w[v2 v3]
    assert_equal %w[v2 v3], ThecoreUiCommons.swagger_api_versions

    ThecoreUiCommons.swagger_api_versions = nil
    assert_equal [], ThecoreUiCommons.swagger_api_versions
  end
end
