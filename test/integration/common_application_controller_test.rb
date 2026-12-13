# frozen_string_literal: true

require 'test_helper'
require 'open3'

# What every controller inheriting the host's ApplicationController gets (docs/BEHAVIOUR_INVENTORY.md,
# seam "Common ApplicationController").
class CommonApplicationControllerTest < ActionDispatch::IntegrationTest
  # A clean child process: no JUnit report, no coverage (CI's RUBYOPT) printing to its output.
  CLEAN_ENV = { 'RAILS_ENV' => 'development', 'JUNIT_REPORT_DIR' => nil, 'RUBYOPT' => nil }.freeze
  PASSWORD = 'Local-Pass-123!'
  JSON_HEADERS = { 'Accept' => 'application/json' }.freeze

  def sign_in_worker
    user = User.create!(email: 'worker@example.com', password: PASSWORD, password_confirmation: PASSWORD)
    post '/users/sign_in', params: { user: { email: user.email, password: PASSWORD } }
    assert_redirected_to '/landing'
  end

  test "UIC-024 the concern is included in the host's ApplicationController and Devise's controllers" do
    assert_includes ApplicationController.ancestors, ConcernCommonApplicationController
    assert_includes Devise::SessionsController.ancestors, ConcernCommonApplicationController
    assert_includes InfoController.ancestors, ConcernCommonApplicationController
  end

  test 'UIC-026 an anonymous denied page redirects to the sign-in page with the message' do
    get '/denied'
    assert_redirected_to 'http://www.example.com/'
    assert_equal 'Nope', flash[:alert]

    follow_redirect!
    assert_select 'div.alert.alert-danger', text: 'Nope'

    get '/denied', params: { silent: 1 }
    assert_equal 'You are not authorized to access this page.', flash[:alert]
  end

  test 'UIC-026 a denied XHR or JSON request gets 403 with the message' do
    [['/denied', { 'X-Requested-With' => 'XMLHttpRequest' }], ['/denied.json', {}],
     ['/denied', JSON_HEADERS]].each do |path, headers|
      get path, headers: headers
      assert_response :forbidden, "#{path} #{headers}"
      assert_equal({ 'error' => 'Nope' }, response.parsed_body)
    end
  end

  test 'UIC-027 a denied signed-in user goes back, or to the landing page, keeping the message' do
    sign_in_worker

    get '/denied'
    assert_redirected_to '/landing'
    assert_equal 'Nope', flash[:alert]
    assert_nil session['user_return_to']

    get '/denied', headers: { 'Referer' => 'http://www.example.com/page' }
    assert_redirected_to 'http://www.example.com/page'

    get '/denied', headers: { 'Referer' => 'https://evil.example/x' }
    assert_redirected_to '/landing'
  end

  test 'UIC-028 the page asked for is remembered for after sign-in' do
    get '/info/swagger/v2?a=1'
    assert_equal '/info/swagger/v2?a=1', session['user_return_to']

    get '/page', headers: { 'X-Requested-With' => 'XMLHttpRequest' }
    get '/page.json'
    get '/page', headers: JSON_HEADERS
    get '/users/sign_in'
    post '/users/sign_in', params: { user: { email: 'nobody@example.com', password: 'x' } }
    assert_equal '/info/swagger/v2?a=1', session['user_return_to']
  end

  test 'UIC-028 only the path and query of a location are kept' do
    get '/store', params: { to: '//evil.example/x?y=1' }
    assert_equal '/x?y=1', response.body

    get '/store', params: { to: 'https://evil.example/x' }
    assert_equal '/x', response.body
  end

  test "UIC-029 the concern's helpers are not actions" do
    assert_equal Set['swagger'], InfoController.action_methods
  end

  # Development reloads ApplicationController: the concern must come back with it.
  test 'UIC-031 the concern survives a code reload' do
    dummy = File.expand_path('../dummy', __dir__)
    script = 'Rails.application.reloader.reload!; ' \
             'print ApplicationController.include?(ConcernCommonApplicationController)'
    output, status = Open3.capture2e(CLEAN_ENV, 'bin/rails',
                                     'runner', script, chdir: dummy)

    assert status.success?, output
    assert_equal 'true', output.lines.last.to_s.strip
  end
end
