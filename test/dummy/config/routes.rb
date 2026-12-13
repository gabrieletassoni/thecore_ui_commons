Rails.application.routes.draw do
  # Dummy-only probes (test/integration/common_application_controller_test.rb); the gem's own routes
  # come from its config/routes.rb.
  get "/denied" => "probes#denied"
  get "/landing" => "probes#landing"
  get "/page" => "probes#page"
  get "/store" => "probes#store"
end
