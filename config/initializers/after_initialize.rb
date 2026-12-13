# to_prepare runs at boot and after every code reload, which rebuilds ApplicationController without
# the concern (UIC-031).
Rails.application.config.to_prepare do
    ApplicationController.include(ConcernCommonApplicationController)
end
