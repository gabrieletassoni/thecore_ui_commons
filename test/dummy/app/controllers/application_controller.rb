class ApplicationController < ActionController::Base
  private

  # Host contract (UIC-019, ADR 0014 kind C): every host gets thecore_ui_rails_admin's
  # after_sign_in_path_for (UIRA-038), never the sign-in page itself.
  def after_sign_in_path_for(_resource)
    '/landing'
  end
end
