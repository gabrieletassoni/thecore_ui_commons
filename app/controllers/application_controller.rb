# The fallback for a host without its own ApplicationController: config/initializers/after_initialize.rb
# includes ConcernCommonApplicationController into it (UIC-024).
class ApplicationController < ActionController::Base
end
