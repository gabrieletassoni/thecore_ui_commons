require "test_helper"

# ConcernCommonApplicationController handles a request without a valid authenticity token with
# :null_session (GitHub #7): the action runs, but against a throwaway session and cookie jar. So a
# forged sign-in (login CSRF) creates no session or remember-me cookie, and a forged sign-out leaves
# the real session alone. Devise's "new session" page is the probe: it redirects a signed-in user and
# renders the form for everyone else.
class ForgeryNullSessionTest < ActionDispatch::IntegrationTest
  PASSWORD = "Local-Pass-123!".freeze

  setup do
    @forgery_protection = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    @user = User.create!(email: "worker@example.com", password: PASSWORD, password_confirmation: PASSWORD)
  end

  teardown do
    ActionController::Base.allow_forgery_protection = @forgery_protection
  end

  test "UIC-025 the strategy is NullSession" do
    assert_equal ActionController::RequestForgeryProtection::ProtectionMethods::NullSession,
                 ApplicationController.forgery_protection_strategy
  end

  test "UIC-025 a sign-in with the form's token signs the user in" do
    sign_in_with authenticity_token: form_token

    assert_signed_in
  end

  test "UIC-025 a sign-in without a token creates no session and no remember-me cookie" do
    sign_in_with authenticity_token: nil

    assert_devise_ran
    assert_nil response.headers["Set-Cookie"], "a forged sign-in must not set any cookie"
    assert_nil cookies["remember_user_token"]
    assert_signed_out
  end

  test "UIC-025 a sign-in with a wrong token creates no session" do
    open_session_with_form
    sign_in_with authenticity_token: "forged"

    assert_devise_ran
    assert_nil response.headers["Set-Cookie"], "a forged sign-in must not set any cookie"
    assert_signed_out
  end

  test "UIC-025 a sign-out without a token leaves the session signed in" do
    sign_in_with authenticity_token: form_token
    assert_signed_in

    delete destroy_user_session_path

    assert_devise_ran
    assert_signed_in
  end

  private

  def form_token
    open_session_with_form
    css_select("form input[name=authenticity_token]").first&.[]("value") ||
      flunk("the sign-in form has no authenticity_token")
  end

  def open_session_with_form
    get new_user_session_path
    assert_response :ok
  end

  def sign_in_with(authenticity_token:)
    params = { user: { email: @user.email, password: PASSWORD, remember_me: "1" } }
    params[:authenticity_token] = authenticity_token if authenticity_token
    post user_session_path, params: params
  end

  # :null_session lets the action run against the throwaway session; :exception would answer 422.
  def assert_devise_ran
    assert_response :redirect, "expected Devise to run (a 422 means the strategy became :exception)"
  end

  def assert_signed_in
    get new_user_session_path
    assert_response :redirect, "expected a signed-in session (Devise redirects it away from sign-in)"
  end

  def assert_signed_out
    get new_user_session_path
    assert_response :ok, "expected no session (Devise renders the sign-in form)"
  end
end
