# frozen_string_literal: true

require 'test_helper'

# Who sees the Swagger page (docs/BEHAVIOUR_INVENTORY.md, UIC-070): only an active signed-in User, the
# same User model_driven_api asks for the spec the page loads (MDA-097, #30).
class SwaggerAccessTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  PASSWORD = 'Local-Pass-123!'

  setup do
    ThecoreUiCommons.swagger_api_versions = %w[v2 v3]
    # The last unlocked user can't be locked (User validation): keep another one around.
    User.create!(email: 'other@example.com', password: PASSWORD, password_confirmation: PASSWORD)
    @user = User.create!(email: 'worker@example.com', password: PASSWORD, password_confirmation: PASSWORD)
  end

  teardown { ThecoreUiCommons.swagger_api_versions = nil }

  test 'UIC-070 without a session the page redirects to sign-in and remembers itself' do
    get '/info/swagger/v3'

    assert_redirected_to 'http://www.example.com/users/sign_in'
    assert_equal '/info/swagger/v3', session['user_return_to']
    assert_no_match(/swagger-ui/, response.body)
  end

  test 'UIC-070 a locked user is sent to sign-in and never sees the page' do
    @user.update!(locked: true)
    sign_in @user

    get '/info/swagger/v3'

    assert_redirected_to 'http://www.example.com/users/sign_in'
    assert_no_match(/swagger-ui/, response.body)
  end

  test 'UIC-070 an active signed-in user gets the page' do
    sign_in @user

    get '/info/swagger/v3'

    assert_response :ok
    assert_select "#swagger-ui[data-spec-url='/api/v3/info/swagger.json']"
  end

  test 'UIC-005 the bare page redirects to the highest version without a session too' do
    get '/info/swagger'

    assert_redirected_to 'http://www.example.com/info/swagger/v3'
  end

  test 'UIC-070 a version not discovered asks for sign-in too, telling nothing about versions' do
    get '/info/swagger/v99'

    assert_redirected_to 'http://www.example.com/users/sign_in'
  end
end
