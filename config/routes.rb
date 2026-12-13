Rails.application.routes.draw do
    scope ENV.fetch("RAILS_RELATIVE_URL_ROOT", "/") do
        controllers = {
            sessions: "users/sessions"
        }
        controllers[:omniauth_callbacks] = 'users/omniauth_callbacks' if ThecoreAuthCommons.oauth_vars?
        devise_for :users, controllers: controllers
    end
    
    devise_scope :user do
        scope ENV.fetch("RAILS_RELATIVE_URL_ROOT", "/") do
            root to: "devise/sessions#new"
        end
    end

    scope ENV.fetch("RAILS_RELATIVE_URL_ROOT", "/") do
        # 302, not 301: the target is the highest version the host serves today (v2 when none is
        # discovered), which changes when a host adds one (UIC-005).
        get '/info/swagger', format: false, to: redirect(status: 302) { |_params, req|
            "#{req.path.chomp('/')}/#{ThecoreUiCommons.swagger_api_versions.last || 'v2'}"
        }
        get '/info/swagger/:version', to: 'info#swagger'
    end
end