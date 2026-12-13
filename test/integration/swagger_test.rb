require "test_helper"

# The Swagger UI page (docs/BEHAVIOUR_INVENTORY.md, seam "Swagger version discovery and Swagger UI page").
class SwaggerTest < ActionDispatch::IntegrationTest
  teardown { ThecoreUiCommons.swagger_api_versions = nil }

  test "UIC-005 the bare page redirects to the highest discovered version" do
    ThecoreUiCommons.swagger_api_versions = %w[v2 v3]

    %w[/info/swagger /info/swagger/ /info/swagger?x=1].each do |path|
      get path
      assert_response :found
      assert_equal "http://www.example.com/info/swagger/v3", response.location, path
    end
  end

  test "UIC-005 with no discovered version the bare page redirects to v2" do
    get "/info/swagger"

    assert_response :found
    assert_equal "http://www.example.com/info/swagger/v2", response.location
  end

  test "UIC-005 /info/swagger.json answers 404" do
    get "/info/swagger.json"

    assert_response :not_found
  end

  test "UIC-007 the version is stripped to letters and digits and must be a discovered one" do
    ThecoreUiCommons.swagger_api_versions = %w[v2 v3]

    get "/info/swagger/v3"
    assert_response :ok

    ["/info/swagger/v99", "/info/swagger/V2", "/info/swagger/v2%3Cscript%3E", "/info/swagger/%20"].each do |path|
      get path
      assert_response :not_found, path
    end
  end

  test "UIC-007 with no discovered version any non-blank stripped version renders, a blank one is 404" do
    get "/info/swagger/v2%3Cscript%3E"
    assert_response :ok
    assert_match %r{/api/v2script/info/swagger\.json}, response.body
    assert_no_match %r{<script>/info}, response.body

    get "/info/swagger/%20"
    assert_response :not_found
  end

  test "UIC-009 only HTML" do
    get "/info/swagger/v2.json"

    assert_response :not_acceptable
  end

  test "UIC-010 the Version Nav Banner lists every version, the current one highlighted" do
    ThecoreUiCommons.swagger_api_versions = %w[v2 v3]
    get "/info/swagger/v3"

    assert_select "div#version-nav", text: /API version:/
    assert_select "div#version-nav a[href='/info/swagger/v2']", text: "v2"
    assert_select "div#version-nav a.current[href='#']", text: "v3"
    assert_operator response.body.index('id="version-nav"'), :<, response.body.index('id="swagger-ui"')
  end

  test "UIC-010 no banner with one version" do
    ThecoreUiCommons.swagger_api_versions = %w[v2]
    get "/info/swagger/v2"

    assert_response :ok
    assert_select "#version-nav", count: 0
  end
end
