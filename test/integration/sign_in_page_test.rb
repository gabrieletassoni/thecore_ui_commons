# frozen_string_literal: true

require 'test_helper'
require 'minitest/mock'

# The sign-in page every host shows at / (docs/BEHAVIOUR_INVENTORY.md, seam "Sign-in routes and layout").
class SignInPageTest < ActionDispatch::IntegrationTest
  PASSWORD = 'Local-Pass-123!'

  def app_name_setting(raw)
    ThecoreSettings::Setting.create!(ns: 'main', key: 'app_name', raw: raw)
  end

  def with_env(name, value)
    old = ENV.fetch(name, nil)
    value.nil? ? ENV.delete(name) : ENV[name] = value
    yield
  ensure
    old.nil? ? ENV.delete(name) : ENV[name] = old
  end

  test 'UIC-013 the sign-in layout' do
    ActionController::Base.allow_forgery_protection = true
    %w[/ /users/sign_in].each do |path|
      get path
      assert_response :ok, path
      assert_select 'html[lang=en]'
      assert_select "head meta[charset='UTF-8']"
      assert_select "head meta[name=viewport][content='width=device-width, initial-scale=1']"
      assert_select "head link[rel=icon][type='image/svg+xml'][href*='app_logo']"
      assert_select 'head meta[name=turbo-cache-control][content=no-cache]'
      assert_select "head meta[name=theme-color][content='#3b4e59']"
      assert_select 'head meta[name=csrf-token]'
      assert_select "head link[rel=stylesheet][href*='devise/sessions'][media=all][data-turbo-track=reload]"
      assert_select "head script[src*='devise/sessions'][defer][data-turbo-track=reload]"
      assert_select "body link[rel=apple-touch-icon][href*='logo']"
      assert_select 'div.logos img#main-menu-app-logo'
      assert_select "div.login-methods form[action='/users/sign_in']"
      assert_select 'div#footer'
      assert_select 'div#appversion'
    end
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  test 'UIC-014 the page title is the setting, else APP_NAME, else Thecore' do
    with_env('APP_NAME', 'EnvApp') do
      get '/'
      assert_select 'title', text: 'EnvApp'

      app_name_setting('SetApp')
      get '/'
      assert_select 'title', text: 'SetApp'
    end

    with_env('APP_NAME', nil) do
      ThecoreSettings::Setting.delete_all
      get '/'
      assert_select 'title', text: 'Thecore'
    end
  end

  test 'UIC-014 an unreadable setting counts as missing' do
    unreadable = ->(*) { raise ActiveRecord::StatementInvalid, 'no thecore_settings table' }
    ThecoreSettings::Setting.stub(:where, unreadable) do
      with_env('APP_NAME', 'EnvApp') do
        get '/'
        assert_select 'title', text: 'EnvApp'
      end
    end
  end

  test 'UIC-015 the app version on the page' do
    version = Rails.root.join('version')
    File.write(version, "3.9.9\n")
    get '/'
    assert_includes response.body, "<div id=\"appversion\">3.9.9\n</div>"

    File.delete(version)
    get '/'
    assert_includes response.body, '<div id="appversion"></div>'
  ensure
    FileUtils.rm_f(version)
  end

  test 'UIC-016 a flash is an escaped alert div with no close button' do
    User.create!(email: 'worker@example.com', password: PASSWORD, password_confirmation: PASSWORD)
    post '/users/sign_in', params: { user: { email: 'worker@example.com', password: 'Wrong-Pass-123!' } }

    assert_response :unauthorized
    assert_select 'div.alert.alert-danger.alert-dismissible', text: 'Invalid credentials or password.'
    assert_select 'div.alert button', count: 0
  end

  test 'UIC-020 the mobile web-app meta tag' do
    get '/'

    assert_includes response.body, '<meta name="mobile-web-app-capable" content="yes">'
  end

  test 'UIC-022 logos and footer are overridable partials' do
    get '/'

    assert_select "img#main-menu-app-logo.main-menu-app-logo[src*='app_logo']"
    assert_select 'h1#main-menu-app-header'
    assert_select 'h2#main-menu-app-description'
    assert_select "#footer a[href='https://github.com/gabrieletassoni/'] img[src*='logo']"
    assert_select "#footer a[href='https://github.com/gabrieletassoni/model_driven_api']", text: 'Model Driven API'
  end

  test 'UIC-019 a signed-in user is sent away from the sign-in page' do
    user = User.create!(email: 'worker@example.com', password: PASSWORD, password_confirmation: PASSWORD)
    post '/users/sign_in', params: { user: { email: user.email, password: PASSWORD } }

    %w[/ /users/sign_in].each do |path|
      get path
      assert_redirected_to '/landing', path
      assert_equal 'You are already signed in.', flash[:alert]
    end
  end
end

# The helpers and assets of the sign-in page.
class SignInAssetsTest < ActionView::TestCase
  include ThecoreHelper

  test 'UIC-017 flash type to CSS class' do
    assert_equal 'alert-success', bootstrap_class_for(:success)
    assert_equal 'alert-error', bootstrap_class_for('error')
    assert_equal 'alert-danger', bootstrap_class_for(:alert)
    assert_equal 'alert-info', bootstrap_class_for('notice')
    assert_equal 'warning', bootstrap_class_for(:warning)
    assert_equal 'timedout', bootstrap_class_for('timedout')
    assert_raises(NoMethodError) { bootstrap_class_for(nil) }
  end

  test 'UIC-021 the sign-in stylesheet and its extension point' do
    css = Rails.application.assets['devise/sessions.css'].to_s

    assert_includes css, '.contained'
    assert_includes css, '#appversion'
    assert_includes css, 'input[name=commit]'
    assert_match(/\.alert\s*\{[^}]*z-index:\s*9999 !important/, css)
    assert_equal '', Rails.application.assets['devise/custom/sessions.css'].to_s.strip
  end

  test 'UIC-023 the sign-in script is an empty extension point' do
    assert_equal '', Rails.application.assets['devise/sessions.js'].to_s.gsub(%r{//.*$}, '').strip
  end
end

# The sign-in routes (UIC-011, UIC-012).
class SignInRoutesTest < ActionDispatch::IntegrationTest
  test 'UIC-011 the sign-in routes' do
    routes = Rails.application.routes
    assert_equal({ controller: 'users/sessions', action: 'new' }, routes.recognize_path('/users/sign_in', method: :get))
    assert_equal({ controller: 'users/sessions', action: 'create' },
                 routes.recognize_path('/users/sign_in', method: :post))
    assert_equal({ controller: 'users/sessions', action: 'destroy' },
                 routes.recognize_path('/users/sign_out', method: :delete))
    assert_equal({ controller: 'users/sessions', action: 'new' }, routes.recognize_path('/', method: :get))
    %w[/users/password/new /users/sign_up /users/unlock/new].each do |path|
      assert_raises(ActionController::RoutingError, path) { routes.recognize_path(path, method: :get) }
    end
  end

  test 'UIC-012 OAuth callbacks go to thecore_auth_commons only with OAuth variables at boot' do
    assert_nil(Devise.mappings[:user].controllers[:omniauth_callbacks].presence&.then do |c|
      c unless c == 'devise/omniauth_callbacks'
    end)
    assert_raises(ActionController::RoutingError) { Rails.application.routes.recognize_path('/users/auth/entra_id/callback') }

    ThecoreAuthCommons.stub(:oauth_vars?, true) do
      Rails.application.reload_routes!
      assert_equal 'users/omniauth_callbacks', Devise.mappings[:user].controllers[:omniauth_callbacks]
    end
  ensure
    Rails.application.reload_routes!
  end
end
