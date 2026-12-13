# The charts helper extension point (UIC-063): an empty module in every view, which ATOMs reopen to add
# chart methods built on rails_charts' helpers (mydeli_models, thecore_tracker_models).
module Helpers
  module ChartsHelper
  end
end

ActiveSupport.on_load(:action_view) { include Helpers::ChartsHelper }
