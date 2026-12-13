puts "CommonApplicationController Concern from ThecoreUiCommons"
require 'active_support/concern'

module ConcernCommonApplicationController
  extend ActiveSupport::Concern

  included do
    # :null_session on purpose (GitHub #7): a tokenless request gets a throwaway session and cookie
    # jar, so a forged sign-in or sign-out neither creates nor ends a session.
    protect_from_forgery with: :null_session, prepend: true

    rescue_from CanCan::AccessDenied, with: :deny_access_with_message

    before_action :store_user_location!, if: :storable_location?
  end

  private

  # A navigational request (HTML, not XHR) is redirected with the message: a signed-in user back to
  # the page they came from on this host, or to after_sign_in_path_for; anyone else to the sign-in
  # page. Any other request gets 403 with the message as JSON (UIC-026, UIC-027).
  def deny_access_with_message(exception)
    unless is_navigational_format? && !request.xhr?
      return render(json: { error: exception.message }, status: :forbidden)
    end

    if user_signed_in?
      # The denied page was stored before the action raised: keeping it would send the user back to
      # it after the redirect, and around again.
      stored_location_for(:user)
      redirect_back_or_to after_sign_in_path_for(current_user), alert: exception.message, allow_other_host: false
    else
      redirect_to main_app.root_url, alert: exception.message
    end
  end

  # The location is NOT stored when:
  # - the request is not a GET (not idempotent);
  # - a Devise controller handles it (Devise::SessionsController would cause a redirect loop);
  # - it is an Ajax request or not navigational (JSON).
  def storable_location?
    request.get? && is_navigational_format? && !devise_controller? && !request.xhr?
  end

  def store_user_location!
    # :user is the scope we are authenticating
    store_location_for(:user, request.fullpath)
  end
end
