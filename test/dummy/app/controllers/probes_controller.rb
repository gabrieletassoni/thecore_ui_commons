# frozen_string_literal: true

# Dummy-only actions the Common ApplicationController tests drive (UIC-026..UIC-028).
class ProbesController < ApplicationController
  def denied
    raise CanCan::AccessDenied, params[:silent] ? nil : 'Nope'
  end

  def landing
    render plain: 'landing'
  end

  def page
    render plain: 'page'
  end

  def store
    store_location_for(:user, params[:to])
    render plain: session['user_return_to'].to_s
  end
end
