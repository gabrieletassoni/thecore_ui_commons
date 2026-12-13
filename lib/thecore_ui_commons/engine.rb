module ThecoreUiCommons
  # The engine: app/, config/ (routes, initializers, locales) and the Version Discovery reset hook.
  class Engine < ::Rails::Engine
    # Version Discovery is memoised: forget it whenever the routes are (re)loaded.
    initializer 'thecore_ui_commons.swagger_api_versions' do
      ActiveSupport.on_load(:after_routes_loaded) { ThecoreUiCommons.reset_swagger_api_versions! }
    end
  end
end
