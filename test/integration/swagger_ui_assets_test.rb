# frozen_string_literal: true

require 'test_helper'

# The Swagger UI files this gem serves and the page script that starts them (docs/BEHAVIOUR_INVENTORY.md,
# UIC-006): public assets, no session needed, unlike the page itself (UIC-070).
class SwaggerUiAssetsTest < ActionDispatch::IntegrationTest
  test 'UIC-006 the Swagger UI files are served by the gem, cacheable, nothing else' do
    base = "/info/swagger-ui/#{ThecoreUiCommons::SWAGGER_UI_VERSION}"
    { 'swagger-ui-bundle.js' => 'javascript', 'swagger-ui-standalone-preset.js' => 'javascript',
      'swagger-ui.css' => 'text/css' }.each do |file, type|
      get "#{base}/#{file}"
      assert_response :ok
      assert_includes response.media_type, type
      assert_match(/max-age=31536000/, response.headers['cache-control'])
    end

    get "#{base}/nope.js"
    assert_response :not_found
    get "#{base}/%2e%2e/%2e%2e/Gemfile"
    assert_response :not_found
  end

  test "UIC-006 the page script starts Swagger UI from the page's spec URL, query configuration and validator off" do
    script = Rails.application.assets['thecore_ui_commons/swagger.js'].to_s

    assert_match(/queryConfigEnabled:\s*false/, script)
    assert_match(/dataset\.specUrl/, script)
    assert_match(/StandaloneLayout/, script)
    # No online validator: it would send the spec URL to a third party and badge a private spec INVALID (#30).
    assert_match(/validatorUrl:\s*null/, script)
  end
end
