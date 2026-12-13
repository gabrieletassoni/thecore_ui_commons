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
  test "UIC-006 the Swagger UI page uses the Swagger UI this gem serves, with a path-only spec URL" do
    get "/info/swagger/v2"

    assert_response :ok
    assert_match(/\A<!DOCTYPE html>/, response.body)
    base = "/info/swagger-ui/#{ThecoreUiCommons::SWAGGER_UI_VERSION}"
    assert_select "link[rel=stylesheet][href='#{base}/swagger-ui.css']"
    assert_select "script[src='#{base}/swagger-ui-bundle.js']"
    assert_select "script[src='#{base}/swagger-ui-standalone-preset.js']"
    assert_select "script[src*='thecore_ui_commons/swagger']"
    assert_select "#swagger-ui[data-spec-url='/api/v2/info/swagger.json']"
    assert_no_match(/cdnjs|jquery|bootstrap/i, response.body)
    assert_select "script:not([src])", count: 0
  end

  test "UIC-006 the spec URL keeps RAILS_RELATIVE_URL_ROOT, read at each request" do
    ENV["RAILS_RELATIVE_URL_ROOT"] = "/backend"
    get "/info/swagger/v2"

    assert_select "#swagger-ui[data-spec-url='/backend/api/v2/info/swagger.json']"
  ensure
    ENV.delete("RAILS_RELATIVE_URL_ROOT")
  end

  test "UIC-006 the Swagger UI files are served by the gem, cacheable, nothing else" do
    base = "/info/swagger-ui/#{ThecoreUiCommons::SWAGGER_UI_VERSION}"
    { "swagger-ui-bundle.js" => "javascript", "swagger-ui-standalone-preset.js" => "javascript",
      "swagger-ui.css" => "text/css" }.each do |file, type|
      get "#{base}/#{file}"
      assert_response :ok
      assert_includes response.media_type, type
      assert_match(/max-age=31536000/, response.headers["cache-control"])
    end

    get "#{base}/nope.js"
    assert_response :not_found
    get "#{base}/%2e%2e/%2e%2e/Gemfile"
    assert_response :not_found
  end

  test "UIC-006 the page script starts Swagger UI from the page's spec URL, query configuration off" do
    script = Rails.application.assets["thecore_ui_commons/swagger.js"].to_s

    assert_match(/queryConfigEnabled:\s*false/, script)
    assert_match(/dataset\.specUrl/, script)
    assert_match(/StandaloneLayout/, script)
  end

  test "UIC-008 no request header reaches the page" do
    get "/info/swagger/v2", headers: { "Host" => "evil.example", "X-Forwarded-Host" => "fwd.example" }

    assert_response :ok
    assert_no_match(/evil\.example|fwd\.example/, response.body)
    assert_select "#swagger-ui[data-spec-url='/api/v2/info/swagger.json']"
  end
end
