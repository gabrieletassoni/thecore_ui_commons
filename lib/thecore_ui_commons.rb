require "thecore_backend_commons"
require "haml"
require "haml-rails"
# require "serviceworker-rails"
require "groupdate"
# require "apexcharts"
require "rails_charts"
require "echarts/speedometer"
require "echarts/vector"
require "echarts/multiple_vectors"
require "echarts/binary"
require "echarts/binary_series"
require "echarts/map"
require "omniauth/rails_csrf_protection"

require "thecore_ui_commons/engine"

module ThecoreUiCommons
	# The Swagger UI vendored in vendor/swagger-ui (VENDORED.md) and served by config/routes.rb.
	SWAGGER_UI_VERSION = "5.36.0".freeze
	SWAGGER_UI_ROOT = File.expand_path("../vendor/swagger-ui", __dir__)

	# A route path counts only when it ends in /api/vN/info/swagger, with Rails' optional format.
	SWAGGER_ROUTE = %r{/api/(v\d+)/info/swagger(?:\(\.:format\))?\z}

	@swagger_api_versions = nil
	@scanned_swagger_api_versions = nil

	class << self
		attr_writer :swagger_api_versions

		# The API versions the host's routes serve a Swagger JSON for, sorted by number. Scanned lazily
		# once (Rails 8 loads routes lazily, so a boot-time scan could see none) and memoised until the
		# routes are loaded again (engine.rb); a list set with swagger_api_versions= wins.
		def swagger_api_versions
			@swagger_api_versions || (@scanned_swagger_api_versions ||= scan_swagger_routes(Rails.application.routes.routes))
		end

		def reset_swagger_api_versions!
			@scanned_swagger_api_versions = nil
		end
	end

	def self.scan_swagger_routes(routes)
		routes
			.filter_map { |r| r.path.spec.to_s[SWAGGER_ROUTE, 1] }
			.uniq { |v| v[1..].to_i }
			.sort_by { |v| v[1..].to_i }
	end

	def self.save_files files
		files.each do |pic|
			upload_dir = Rails.root.join(Settings.ns(:importer).import_from_folder, 'uploads')
			FileUtils.mkdir_p upload_dir
			file_to_upload = Rails.root.join(upload_dir, "uploaded-#{Time.now.strftime("%Y%m%d%H%M%S%L")}-#{pic.original_filename}")
			
			File.open(file_to_upload, 'wb') { |file| file.write(pic.read) } if Regexp.new("\\.#{Settings.ns(:importer).extension.gsub(/ +/, "").split(",").join("|\\.")}$").match? pic.original_filename
		end
	end
end
