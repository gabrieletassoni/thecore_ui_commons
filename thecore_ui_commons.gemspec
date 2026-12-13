$:.push File.expand_path("lib", __dir__)

require_relative "lib/thecore_ui_commons/version"

Gem::Specification.new do |spec|
  spec.name        = "thecore_ui_commons"
  spec.version     = ThecoreUiCommons::VERSION
  spec.authors     = ["Gabriele Tassoni"]
  spec.email       = ["g.tassoni@bancolini.com"]
  spec.homepage    = "https://github.com/gabrieletassoni/thecore_ui_commons"
  spec.summary     = "Common artifacts for the UIs."
  spec.description = "Engine to serve configurations and rails module useful for all the UIs."
  spec.license     = "MIT"
  
  # Prevent pushing this gem to RubyGems.org. To allow pushes either set the "allowed_push_host"
  # to allow pushing to a single host or delete this section to allow pushing to any host.
  spec.metadata["allowed_push_host"] = "https://rubygems.org"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/gabrieletassoni/thecore_ui_commons"
  spec.metadata["changelog_uri"] = "https://github.com/gabrieletassoni/thecore_ui_commons/blob/release/3/CHANGELOG.md"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib}/**/*", "vendor/swagger-ui/*", "LICENSE", "Rakefile", "README.md"]
  end

  spec.required_ruby_version = ">= 3.3"

  # The Rails line of the ATOM CI line atom-ci/v3 (thecore ADR 0012): the only line this gem is
  # tested on. The upper bound stays because ATOMs commit no Gemfile.lock.
  spec.add_dependency "rails", ">= 8.1", "< 8.2"
  spec.add_dependency "thecore_backend_commons", "~> 3.0"
  # 3.7.1 refuses a locked user on every login channel exactly like a wrong password (private tracker
  # #6051): this gem no longer signs them out itself, with a message telling that the account exists.
  spec.add_dependency "thecore_auth_commons", "~> 3.7", ">= 3.7.1"
  # 2.x: no ActiveSupport::Configurable (deprecated on Rails 8.1, gone in 8.2); every host resolves it.
  spec.add_dependency "omniauth-rails_csrf_protection", "~> 2.0"
  # thecore_ui_commons.js requires its echarts.min.js on every RailsAdmin page (UIC-049).
  spec.add_dependency "rails_charts", "~> 1.0"
end
