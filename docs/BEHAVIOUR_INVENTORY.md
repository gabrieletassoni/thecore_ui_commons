# Behaviour inventory: thecore_ui_commons

- **ATOM**: thecore_ui_commons, release line 3 (3.6.0)
- **Last full audit**: none
- **Seams**: Swagger version discovery and Swagger UI page (not drafted) · Sign-in routes and layout (not drafted) · Common ApplicationController (CSRF, access denied, stored location) (not drafted) · OmniAuth request-phase CSRF (not drafted) · File upload to the importer folder (not drafted) · ECharts helpers (not drafted) · Assets, layouts and white label views (not drafted) · Seeds (not drafted)

The functional description of this ATOM and its test backlog (thecore ADR 0013). Entries are
drafted and confirmed seam by seam with the `behaviour-inventory` skill (thecore-skills plugin);
only `confirmed` entries drive `/tdd`, and test names start with the entry id (prefix `UIC-`, to
confirm with the first draft). Inventory, tests and code change in the same commit.

## Optional integrations

Every guard on a constant outside the gemspec's dependency closure, classified at the ATOM test
standard adoption (thecore_ui_commons#9, 2026-12-06) per thecore ADR 0014.

| guard | seam | kind | action |
| --- | --- | --- | --- |
| `config/initializers/assets.rb` `Rails.application.config.assets` (unguarded: Sprockets, not a dependency) and the sign-in layout's SCSS (`app/assets/stylesheets/devise`) | Assets, layouts and white label views | C | host contract: the host's asset pipeline (Sprockets + sassc-rails, which the hosts run for RailsAdmin); the Dummy app gets them from the Gemfile's dev/test gems `sprockets-rails` and `sassc-rails` and `test/dummy/app/assets/config/manifest.js` |
| `config/initializers/after_initialize.rb` `ApplicationController` (unguarded) | Common ApplicationController | C | host contract: the host's `ApplicationController` (this engine's `app/controllers/application_controller.rb` when the host has none), into which `ConcernCommonApplicationController` is included; the Dummy app's `test/dummy/app/controllers/application_controller.rb` |
| `config/routes.rb` `ThecoreAuthCommons.respond_to?(:oauth_vars?)`, until 3.5 | Sign-in routes and layout | D | dead branch: `oauth_vars?` exists since thecore_auth_commons 3.5.2 and the gemspec requires `>= 3.7.1`; the probe was deleted at the adoption, `ThecoreAuthCommons.oauth_vars?` alone decides the OmniAuth callbacks controller |

Not integrations: the Swagger version discovery reads the host's routes (`api/vN/info/swagger`, drawn
by model_driven_api when the host loads it, ADR 0003) and names no constant of it: with no such
route the list is empty. `Settings.app_name rescue "Thecore"` in `layouts/_head.html.erb` and
`Settings.ns(:importer)` in `ThecoreUiCommons.save_files` are thecore_settings, inside the
dependency closure (via thecore_backend_commons). The `rails_admin.send(...)` in
`thecore_utils/_drag_drop_uploader.html.erb` is inside a commented usage example, not code.
