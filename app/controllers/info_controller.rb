class InfoController < ApplicationController
    layout 'swagger'
    def swagger
        @version = params[:version].to_s.gsub(/[^a-zA-Z0-9]/, '')
        @versions = ThecoreUiCommons.swagger_api_versions
        # A version no route serves has no page (UIC-007); with no discovered version only a blank one.
        return head(:not_found) if @version.blank? || (@versions.any? && @versions.exclude?(@version))

        # Path-only URLs (UIC-006, UIC-008): same origin, no request header reflected in the page.
        root = ENV.fetch('RAILS_RELATIVE_URL_ROOT', '').chomp('/')
        @swagger_json_url = "#{root}/api/#{@version}/info/swagger.json"
        @swagger_ui_path = "#{root}/info/swagger-ui/#{ThecoreUiCommons::SWAGGER_UI_VERSION}"
    end
end
