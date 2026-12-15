# Behaviour inventory: thecore_ui_commons

- **ATOM**: thecore_ui_commons, release line 3 (3.7.0)
- **Last full audit**: 2026-12-13 (every seam confirmed by the maintainer)
- **Seams**: [Swagger version discovery and Swagger UI page](#swagger-version-discovery-and-swagger-ui-page) · [Sign-in routes and layout](#sign-in-routes-and-layout) · [Common ApplicationController](#common-applicationcontroller) · [OmniAuth request-phase CSRF](#omniauth-request-phase-csrf) · [File upload to the importer folder](#file-upload-to-the-importer-folder) · [ECharts helpers](#echarts-helpers) · [Assets and shared views](#assets-and-shared-views) · [Translations](#translations) · [Engine wiring and dependencies](#engine-wiring-and-dependencies) · [Seeds](#seeds)

Phase B of the ATOM test standard (thecore#43, 2026-12-13): every seam confirmed; the disputed entries
were fixed or dropped in 3.7.0 (#10-#23) and every confirmed entry has an id-named test (#24-#29).

The functional description of this ATOM and its test backlog (thecore ADR 0013). Entries are
drafted and confirmed seam by seam with the `behaviour-inventory` skill (thecore-skills plugin);
only `confirmed` entries drive `/tdd`, and test names start with the entry id (prefix `UIC-`).
Inventory, tests and code change in the same commit.

Seam map, changed from the stub: the white-label `before_action` moved to [Common
ApplicationController](#common-applicationcontroller) (it lives in the engine's
`ApplicationController`); the old "Assets, layouts and white label views" is split into [Assets and
shared views](#assets-and-shared-views), [Translations](#translations) and [Engine wiring and
dependencies](#engine-wiring-and-dependencies) (the boot-time initializers and the gemspec). Every
shipped file belongs to one seam: `lib/thecore_ui_commons/version.rb`, `lib/thecore_ui_commons/engine.rb`
(a non-isolated engine whose only initializer is UIC-004's routes hook), the empty rake file `lib/tasks/thecore_ui_commons_tasks.rake` (no
task) and `app/views/.keep` are internal to Engine wiring. ECharts comes from rails_charts' assets;
the one third-party package vendored here is Swagger UI (`vendor/swagger-ui`, UIC-006).

Values below come from probes in the Dummy app on PostgreSQL on 2026-12-13 (the draft, against 3.6.0) (a scratch test, deleted
afterwards; output kept outside the repo), with the bundle CI resolves after `bundle update`
(rails 8.1.4.1, thecore_auth_commons 3.17.0, thecore_backend_commons 3.19.0, thecore_settings 3.7.2,
devise 5.0.4, omniauth 2.4.2, omniauth-rails_csrf_protection 2.0.1, rails_charts 1.0.0,
groupdate 6.8.0, haml 6.4.0, kaminari 1.3.3, sprockets 4.4.1, sassc-rails 2.1.2), and from
`bin/rails runner` in the MyApp ACME host (3.23.94, thecore_ui_rails_admin 3.13.0) where an entry
says so. "Read only" marks a value taken from the code without a probe.

Callers were searched in the ten host clones (`vendor/hosts/*`, their own code and every gem in their
`vendor/bundle`), MyApp ACME (the backend), the ATOM checkouts in `vendor/submodules/*` and
`vendor/atoms/*`. Every release/3 host resolves thecore_ui_commons 3.6.0 through
thecore_ui_rails_admin (`lib/thecore_ui_rails_admin.rb:1`, gemspec `~> 3.1`); the five MyStore /
MyFleet hosts also through thecore_download_documents (gemspec `~> 3.0`), which uses nothing of it
that a search finds.

## Swagger version discovery and Swagger UI page

The API documentation page. `ThecoreUiCommons.swagger_api_versions` / `swagger_api_versions=` /
`scan_swagger_routes` (`lib/thecore_ui_commons.rb:18-36`), the routes `GET /info/swagger` and
`GET /info/swagger/:version` (`config/routes.rb:16-19`, inside `scope RAILS_RELATIVE_URL_ROOT`),
`InfoController#swagger` (`app/controllers/info_controller.rb`), the view `app/views/info/swagger.html.erb`
(Version Nav Banner and the Swagger UI bootstrap script) and the layout `app/views/layouts/swagger.html.erb`.
Swagger UI 5.36.0 is vendored in `vendor/swagger-ui` and served as is by a `Rack::Files` mount at
`/info/swagger-ui/5.36.0` (`config/routes.rb`); the page's own script and CSS are
`thecore_ui_commons/swagger.{js,css}` (precompile list). Up to 3.6.0 Swagger UI 3.19.5 came from cdnjs. `InfoController < ApplicationController`, so the [Common
ApplicationController](#common-applicationcontroller) applies (its stored location, UIC-028).

Callers outside this gem: model_driven_api draws `api/v3/info/swagger` and `api/v2/info/swagger`
(`config/routes.rb:24,73`), so the live discovery in MyApp ACME answers `["v2", "v3"]`; people and
frontend developers open `/info/swagger` in every host. No code outside this gem calls
`swagger_api_versions` or `scan_swagger_routes`. ADR 0002 (route introspection, amended 2026-12-13 for the memoised scan) and
ADR 0003 (no model_driven_api dependency) apply; the startup scan was replaced by a scan per call in
`00865f1` (2026-06-09); the maintainer chose a memoised lazy scan ([#10](https://github.com/gabrieletassoni/thecore_ui_commons/issues/10)).

| id | risk | status | test |
| --- | --- | --- | --- |
| UIC-001 | host contract | confirmed | `test/thecore_ui_commons_test.rb` |
| UIC-002 | other | confirmed | `test/thecore_ui_commons_test.rb` |
| UIC-003 | other | confirmed | `test/thecore_ui_commons_test.rb` |
| UIC-004 | other | confirmed | `test/thecore_ui_commons_test.rb` |
| UIC-005 | host contract | confirmed | `test/integration/swagger_test.rb`, `test/integration/swagger_access_test.rb` |
| UIC-006 | host contract | confirmed | `test/integration/swagger_test.rb`, `test/integration/swagger_ui_assets_test.rb` |
| UIC-007 | security | confirmed | `test/integration/swagger_test.rb` |
| UIC-008 | security | confirmed | `test/integration/swagger_test.rb` |
| UIC-009 | other | confirmed | `test/integration/swagger_test.rb` |
| UIC-010 | other | confirmed | `test/integration/swagger_test.rb` |
| UIC-070 | security | confirmed | `test/integration/swagger_access_test.rb` |

**UIC-001 Version discovery reads the host's routes.** Given routes whose paths are
`/api/v2/info/swagger(.:format)`, `/api/v3/info/swagger(.:format)`, `/api/v2/users(.:format)` and
`/info/swagger/v2(.:format)`, when `ThecoreUiCommons.scan_swagger_routes(routes)`, then
`["v2", "v3"]`. In MyApp ACME (model_driven_api routes), `ThecoreUiCommons.swagger_api_versions` is
`["v2", "v3"]`.

**UIC-002 Versions sort by number.** Given swagger routes for `v10`, `v2`, `v9`, when scanned, then
`["v2", "v9", "v10"]`.

**UIC-003 Strict matching, one entry per version.** Given the paths `/api/v2/info/swagger(.:format)`,
`/api/v2/info/swagger.json`, `/x/api/v1/info/swagger_other`, `/api/vx/info/swagger`,
`/api/v1/info/swagger`, `/api/v01/info/swagger` and `/backend/api/v3/info/swagger`, when scanned, then
`["v1", "v2", "v3"]`: only a path ending in `/api/vN/info/swagger` (optionally `(.:format)`) counts,
whatever comes before it, and each version number appears once, in its first spelling (`v01` after
`v1` is dropped). Fixed in 3.7.0 ([#10](https://github.com/gabrieletassoni/thecore_ui_commons/issues/10)):
before it, any path containing `/api/vN/info/swagger` counted and `v01` / `v1` were two versions
(`["v1", "v01", "v2"]`).

**UIC-004 Discovery is scanned once and memoised.** Given a host with no `api/vN/info/swagger` route
(the Dummy app), when `ThecoreUiCommons.swagger_api_versions`, then `[]`. The routes are scanned on the
first call and the result is kept; whenever the routes are (re)loaded (the `after_routes_loaded` load
hook, which Rails runs on the lazy first load and after a code reload in development) the memo is
forgotten and the next call scans again. After `swagger_api_versions = ["v2", "v3"]` that list is
returned until it is set back to `nil`. Fixed in 3.7.0
([#10](https://github.com/gabrieletassoni/thecore_ui_commons/issues/10)): before it, the routes were
scanned again on every call.

**UIC-005 The bare page redirects to the highest version.** Given discovered versions `["v2", "v3"]`,
when `GET /info/swagger`, `/info/swagger/` or `/info/swagger?x=1`, then `302` to
`http://www.example.com/info/swagger/v3` (the query is dropped); with no discovered version, `302` to
`…/info/swagger/v2`. `GET /info/swagger.json` (any format suffix on the bare path) answers `404`. The
redirect keeps the request's own path prefix (read only for `RAILS_RELATIVE_URL_ROOT`). Fixed in 3.7.0
([#11](https://github.com/gabrieletassoni/thecore_ui_commons/issues/11)): before it, the redirect was
always a `301` to `v2`, and `/info/swagger.json` redirected to `/info/swagger.json/v2`.

**UIC-006 The Swagger UI page.** Given a served version, when an active signed-in User (UIC-070) `GET /info/swagger/v2`,
then `200` HTML (`<!DOCTYPE html>`) in the `swagger` layout (no Bootstrap, jQuery or CDN): the Swagger UI
5.36.0 this gem vendors (`vendor/swagger-ui`, swagger-ui-dist, Apache-2.0) linked from
`<RAILS_RELATIVE_URL_ROOT>/info/swagger-ui/5.36.0/` (`swagger-ui.css`, `swagger-ui-bundle.js`,
`swagger-ui-standalone-preset.js`), the page's own `thecore_ui_commons/swagger.css` and
`thecore_ui_commons/swagger.js` from the host's Sprockets, no inline script, and
`<div id="swagger-ui" data-spec-url="/api/v2/info/swagger.json">`; with `RAILS_RELATIVE_URL_ROOT=/backend`
(read at each request) the spec URL is `/backend/api/v2/info/swagger.json`. The script starts
`SwaggerUIBundle` on `#swagger-ui` with the element's spec URL, `queryConfigEnabled: false`,
`deepLinking: true`, `validatorUrl: null` (no online validator: Swagger UI's default sends the spec URL to
`validator.swagger.io`, which cannot read a private spec and badges it `INVALID`, #30) and the
`StandaloneLayout`; the CSS hides Swagger UI's topbar. The three Swagger UI
files are served as they are (never through Sprockets, whose production CSS compressor cannot parse
them), with `cache-control: public, max-age=31536000, immutable`; any other path under that prefix
answers `404`. The Swagger UI files need no sign-in; the page does since #30 (UIC-070; up to 3.7.0 it
needed none, maintainer 2026-12-13). Fixed in 3.7.0
([#12](https://github.com/gabrieletassoni/thecore_ui_commons/issues/12)): before it, Swagger UI 3.19.5
came from cdnjs without integrity, started by an inline script with an absolute spec URL
(`http://www.example.com:80/api/v2/info/swagger.json`).

**UIC-007 The version segment is stripped to letters and digits and must be served.** For an active
signed-in User (without a session any version page is UIC-070's redirect to sign-in, `v99` included). Given discovered
versions `["v2", "v3"]`, when `GET /info/swagger/v3`, then `200`; `v99`, `V2`, `v2%3Cscript%3E`
(stripped to `v2script`) and `%20` (stripped to blank) answer `404`. Given no discovered version (the
Dummy app), `/info/swagger/v2%3Cscript%3E` renders with the spec URL ending in
`/api/v2script/info/swagger.json` (no `<script>` in the page) and a blank one answers `404`. Fixed in
3.7.0 ([#11](https://github.com/gabrieletassoni/thecore_ui_commons/issues/11)): before it, any version,
blank included, answered `200`.

**UIC-008 No request header reaches the page.** Given `GET /info/swagger/v2` with `Host: evil.example`
and `X-Forwarded-Host: fwd.example`, then neither name appears in the page and the spec URL is
`/api/v2/info/swagger.json`. Fixed in 3.7.0
([#12](https://github.com/gabrieletassoni/thecore_ui_commons/issues/12)): before it, the spec URL's
scheme, host and port came from the request (`…://evil.example:443/api/v2/info/swagger.json`).

**UIC-009 Only HTML.** Given `GET /info/swagger/v2.json`, then `406` (no JSON template).

**UIC-010 The Version Nav Banner.** Given discovered versions `["v2", "v3"]`, when
`GET /info/swagger/v3`, then above `#swagger-ui` a `div#version-nav` with `API version:`, a link
`<a href="/info/swagger/v2">v2</a>` and the current one as `<a href="#" class="current">v3</a>`
(each link is the request path with its last segment replaced). With zero or one version there is no
banner.

**UIC-070 The Swagger page is for an active signed-in User.** `InfoController` runs Devise's
`authenticate_user!` before the page, because the spec it loads needs a User (model_driven_api MDA-097:
an active Devise session on the same host, or a JWT). Given no session, when `GET /info/swagger/v3`, then
`302` to `http://www.example.com/users/sign_in` with `/info/swagger/v3` stored as the page to return to
(UIC-028; the host's `after_sign_in_path_for` sends every User back there, thecore_ui_rails_admin >= 3.11.0,
UIRA-038); the
same for a version not discovered (`v99`): without a session nothing tells which versions exist. Given a
locked User's session (`active_for_authentication?` false), the same redirect: Devise ends the session.
Given an active signed-in User, `200` and the page (UIC-006..UIC-010, a version not discovered `404`).
`GET /info/swagger` still redirects to the highest version without a session (UIC-005). JWT-only
clients read `swagger.json` directly and never open this page. Added in
[#30](https://github.com/gabrieletassoni/thecore_ui_commons/issues/30): before it, the page rendered for
anyone and, without a session, showed "Failed to load API definition … 401" (reported as a bug on a
host's Labs installation).

## Sign-in routes and layout

The browser sign-in page every host shows at `/`. `config/routes.rb:1-14` (`devise_for :users` with
`sessions: "users/sessions"` and, when `ThecoreAuthCommons.oauth_vars?` at boot,
`omniauth_callbacks: "users/omniauth_callbacks"`, plus `root to: "users/sessions#new"`, all inside
`scope ENV.fetch("RAILS_RELATIVE_URL_ROOT", "/")`); the layout `app/views/layouts/devise/sessions.html.erb`
(picked by Rails' layout lookup for every `Devise::SessionsController` subclass) with the partials
`layouts/_head`, `layouts/_logos`, `layouts/_footer`, `shared/_flash`; `ThecoreHelper#bootstrap_class_for`
(`app/helpers/thecore_helper.rb:2-4`); the assets `devise/sessions.css` (`app/assets/stylesheets/devise/sessions.scss`
with `thecore_ui_commons/variables`, `thecore_ui_commons/alerts` and the empty extension point
`devise/custom/sessions.scss`) and `devise/sessions.js` (an empty extension point); `ThecoreHelper#thecore_app_name` (the title). The form itself comes from the host (devise-i18n's
`devise/sessions/new`, bundled by every host). Sign-in, LDAP, locked users and OAuth are thecore_auth_commons'
(`Users::SessionsController`, `Users::OmniauthCallbacksController`, its inventory AUTH-*).

Callers outside this gem: thecore_auth_commons' controllers routed here (and its test Dummy, which
mirrors this `devise_for`, `test/dummy/config/routes.rb:3`); thecore_ui_rails_admin's
`after_sign_in_path_for` (UIRA-038), which every redirect away from the sign-in page uses, and its
`app/assets/stylesheets/devise/custom/sessions.scss`, which wins over this gem's empty one on the asset
path (probed in MyApp ACME: `devise/custom/sessions.scss` resolves to `thecore_ui_rails_admin-3.13.0`);
thecore-example-overrides' `app/views/layouts/_logos.html.erb` and `_footer.html.erb`, which replace this
gem's partials in the hosts that bundle it (all ten); the frontends' and users' bookmarks of `/` and
`/users/sign_in`.

| id | risk | status | test |
| --- | --- | --- | --- |
| UIC-011 | host contract | confirmed | `test/integration/sign_in_page_test.rb` |
| UIC-012 | host contract | confirmed | `test/integration/sign_in_page_test.rb` |
| UIC-013 | host contract | confirmed | `test/integration/sign_in_page_test.rb` |
| UIC-014 | other | confirmed | `test/integration/sign_in_page_test.rb` |
| UIC-015 | other | confirmed | `test/integration/sign_in_page_test.rb` |
| UIC-016 | security | confirmed | `test/integration/sign_in_page_test.rb` |
| UIC-017 | other | confirmed | `test/integration/sign_in_page_test.rb` |
| UIC-018 | security | confirmed | `test/integration/locked_user_sign_in_test.rb` |
| UIC-019 | host contract | confirmed | `test/integration/sign_in_page_test.rb` |
| UIC-020 | other | confirmed | `test/integration/sign_in_page_test.rb` |
| UIC-021 | host contract | confirmed | `test/integration/sign_in_page_test.rb` |
| UIC-022 | host contract | confirmed | `test/integration/sign_in_page_test.rb` |
| UIC-023 | other | confirmed | `test/integration/sign_in_page_test.rb` |

**UIC-011 The sign-in routes.** Given the Dummy app (no OAuth variables), when its routes are
recognised, then `GET /users/sign_in` → `users/sessions#new`, `POST /users/sign_in` →
`users/sessions#create`, `DELETE /users/sign_out` → `users/sessions#destroy` and `GET /` →
`users/sessions#new`; no password, registration or unlock routes (the `User` Devise modules are
thecore_auth_commons'). All are inside the `RAILS_RELATIVE_URL_ROOT` scope read at boot (read only).
Fixed in 3.7.0 ([#13](https://github.com/gabrieletassoni/thecore_ui_commons/issues/13)): before it,
`GET /` went to Devise's own `devise/sessions#new`.

**UIC-012 OAuth callbacks go to thecore_auth_commons.** Given `ThecoreAuthCommons.oauth_vars?` true
when the routes are drawn (`ENTRA_CLIENT_ID` + `ENTRA_CLIENT_SECRET` + `ENTRA_TENANT_ID`, or
`GOOGLE_CLIENT_ID` + `GOOGLE_CLIENT_SECRET`), then `devise_for` routes the OmniAuth callbacks to
`users/omniauth_callbacks`; otherwise no callback controller of ours is named and no
`/users/auth/*/callback` route exists. The providers themselves are fixed when `User` loads, so setting
the variables after boot and reloading the routes draws no `/users/auth/*` route (probed).

**UIC-013 The sign-in layout.** Given no session, when `GET /` or `GET /users/sign_in`, then `200` in
the `devise/sessions` layout: `<html lang="en">` (the current locale), the `_head` partial (charset,
viewport, title, SVG icon `app_logo.svg`, `turbo-cache-control` `no-cache`, `theme-color` `#3b4e59`,
`csrf_meta_tags`, rendered when forgery protection is on), `devise/sessions.css` (media all,
`data-turbo-track="reload"`) and `devise/sessions.js` (deferred), an `apple-touch-icon` link to
`logo.svg` (in the body), the flashes (UIC-016), `div.logos` with `_logos`, the host's form inside
`div.login-methods`, `_footer`, and `div#appversion` (UIC-015).

**UIC-014 The page title.** Given the setting `main.app_name` = `SetApp` (and `APP_NAME=EnvApp`), then
`<title>SetApp</title>`; with no such setting, `<title>EnvApp</title>`; with neither, `Thecore`. A
setting that cannot be read counts as missing. The chain is `ThecoreHelper#thecore_app_name`, the same
as RailsAdmin's name (UIRA-039). Fixed in 3.7.0
([#14](https://github.com/gabrieletassoni/thecore_ui_commons/issues/14)): before it, the title was the
setting or blank, `APP_NAME` ignored, `Thecore` only when reading the setting raised.

**UIC-015 The app version on the page.** Given a file `version` at the host's root containing
`3.9.9\n`, then `<div id="appversion">3.9.9\n</div>`; without the file the div is empty.

**UIC-016 Flash messages.** Given a flash, when `shared/_flash` renders, then one
`<div class="alert <class> alert-dismissible">` per flash holding the escaped message only (no close
button). A wrong password on the form answers `401` with `Invalid credentials or password.` in such an
`alert-danger` div. Fixed in 3.7.0 ([#14](https://github.com/gabrieletassoni/thecore_ui_commons/issues/14)):
before it, each alert carried a Bootstrap close button that did nothing (no Bootstrap JS on the page).

**UIC-017 Flash type to CSS class.** Given `bootstrap_class_for` (a helper available in every view),
then `success` → `alert-success`, `error` → `alert-error`, `alert` → `alert-danger`, `notice` →
`alert-info` (Symbol or String), any other type → the type itself (`warning`, `timedout`), `nil` →
`NoMethodError`.

**UIC-018 This gem answers nothing before thecore_auth_commons.** Given a locked user with the right
password, when `POST /users/sign_in`, then exactly the wrong-password answer: `401`,
`Invalid credentials or password.`, no word "locked" in the page (thecore_auth_commons ≥ 3.7.1 refuses;
this gem signed them out itself up to 3.4.0).

**UIC-019 A signed-in user is sent away from the sign-in page.** Given a signed-in user, when `GET /`
or `GET /users/sign_in`, then `302` to `after_sign_in_path_for` with the alert
`You are already signed in.`. `after_sign_in_path_for` is a host contract (maintainer, 2026-12-13): in
every host thecore_ui_rails_admin's override (UIRA-038) answers the stored page or a RailsAdmin root
action; the Dummy app stubs it with `/landing` (ADR 0014 kind C). Without an override Devise answers
`/`, the sign-in page itself, a redirect loop: this gem defines no default.

**UIC-020 The mobile web-app meta tag.** Given the sign-in page, then the `_head` partial writes
`<meta name="mobile-web-app-capable" content="yes">`. Fixed in 3.7.0
([#14](https://github.com/gabrieletassoni/thecore_ui_commons/issues/14)): before it, the name carried
2,917 trailing spaces, so browsers never recognised it.

**UIC-021 The sign-in stylesheet and its extension point.** Given the host's asset pipeline, when
`devise/sessions.css` compiles, then it holds the variables (UIC-050), the alert placement (UIC-051),
this gem's sign-in rules (gradient body, centred `.contained` box 30vw, `#footer`, `#appversion` at the
top right, `input[name=commit]` button) and, last, `@import '/devise/custom/sessions'`, which takes the
first `devise/custom/sessions.scss` on the asset path: thecore_ui_rails_admin's in MyApp ACME, this
gem's empty file in the Dummy app.

**UIC-022 Logos and footer are overridable partials.** Given no override, then `_logos` renders
`img#main-menu-app-logo.main-menu-app-logo` with `app_logo.svg` and an empty `h1#main-menu-app-header`
and `h2#main-menu-app-description`, and `_footer` renders `Made by` + a link to
`https://github.com/gabrieletassoni/` with `logo.svg` + `using Thecore's Model Driven API` (link to
the model_driven_api repository). A host or ATOM with `app/views/layouts/_logos.html.erb` or
`_footer.html.erb` replaces them (thecore-example-overrides does).

**UIC-023 The sign-in script.** Given `devise/sessions.js`, then it holds only a comment: an empty
extension point the layout still links, with no console output. Fixed in 3.7.0
([#14](https://github.com/gabrieletassoni/thecore_ui_commons/issues/14)): before it, it logged
`I'm in login form` in every visitor's console.

## Common ApplicationController

What every controller inheriting the host's `ApplicationController` gets.
`ConcernCommonApplicationController` (`config/initializers/concern_common_application_controller.rb`),
included by `config/initializers/after_initialize.rb` (in `config.to_prepare`): CSRF
`protect_from_forgery with: :null_session, prepend: true` (GitHub #7, `config/brakeman.ignore`),
`rescue_from CanCan::AccessDenied`, and the private `store_user_location!` / `storable_location?`. The
engine's own `app/controllers/application_controller.rb` is an empty fallback for a host without one.
`setup_white_label` (UIC-030, a white-label view path dead in every release/3 host) was deleted in
3.7.0 ([#17](https://github.com/gabrieletassoni/thecore_ui_commons/issues/17)); its id is not reused.
The Dummy app's `ProbesController` (`/denied`, `/landing`, `/page`, `/store`) drives the tests.
Who inherits it: Devise's controllers (`Devise.parent_controller` is `"ApplicationController"`, so
thecore_auth_commons' `Users::SessionsController` and `Users::OmniauthCallbacksController`),
`InfoController`, and any host controller; none of the ten host clones, MyApp ACME or the ATOM
checkouts has another. RailsAdmin stays out on purpose (thecore_ui_rails_admin's
`RailsAdminAbstractController < ActionController::Base`, its `after_initialize.rb` comment: the
`:null_session` and the redirect here would replace RailsAdmin's `:exception` and its denial message).

Callers outside this gem: MyApp ACME' `app/controllers/application_controller.rb:6` (a `nosemgrep`
that relies on this CSRF setup, private ticket 6260) and every host's own empty `ApplicationController`;
thecore_ui_rails_admin's `after_sign_in_path_for` reads the stored location
(`config/initializers/concern_r_a_application_controller.rb:25`, UIRA-038); thecore_auth_commons'
`omniauth_request_methods_test.rb` comment relies on this gem for the OAuth CSRF (next seam).

| id | risk | status | test |
| --- | --- | --- | --- |
| UIC-024 | host contract | confirmed | `test/integration/common_application_controller_test.rb` |
| UIC-025 | security | confirmed | `test/integration/forgery_null_session_test.rb` |
| UIC-026 | security | confirmed | `test/integration/common_application_controller_test.rb` |
| UIC-027 | security | confirmed | `test/integration/common_application_controller_test.rb` |
| UIC-028 | security | confirmed | `test/integration/common_application_controller_test.rb` |
| UIC-029 | security | confirmed | `test/integration/common_application_controller_test.rb` |
| UIC-031 | other | confirmed | `test/integration/common_application_controller_test.rb` |

**UIC-024 The concern is included in the host's ApplicationController.** Given a host with its own
`ApplicationController < ActionController::Base` (the Dummy app's, MyApp ACME'), when the app is
prepared (`config.to_prepare`, at boot and after every reload), then `ApplicationController` includes
`ConcernCommonApplicationController`, and so do Devise's controllers (`Devise::SessionsController`
included) and `InfoController`. A host without its own gets the engine's empty
`app/controllers/application_controller.rb` (read only).

**UIC-025 CSRF: a tokenless request runs on a throwaway session.** Given forgery protection on and a
user `worker@example.com`, when `POST /users/sign_in` with valid credentials and no or a wrong
`authenticity_token`, then Devise runs (`302`) but no `Set-Cookie` is sent, no `remember_user_token`
is set, and the next `GET /users/sign_in` renders the form (`200`: nobody signed in); a
`DELETE /users/sign_out` without token leaves the session signed in; with the form's token the user is
signed in. The strategy is `NullSession` in the Dummy app and in MyApp ACME.

**UIC-026 A denied action: redirect for pages, 403 for the rest.** Given an anonymous request to an
action that raises `CanCan::AccessDenied, "Nope"`, then `302` to `main_app.root_url`
(`http://www.example.com/`) with flash `alert` `Nope`, shown on the sign-in page in an `alert-danger`
div; with no message, `You are not authorized to access this page.`. An XHR, a `.json` request or
`Accept: application/json` gets `403` with `{"error": "Nope"}`. Fixed in 3.7.0
([#15](https://github.com/gabrieletassoni/thecore_ui_commons/issues/15)): before it, every request got
the `302`.

**UIC-027 A denied signed-in user goes back.** Given a signed-in user, when `GET /denied` raises
`AccessDenied, "Nope"`, then the stored location is forgotten (`session["user_return_to"]` is `nil`)
and the answer is `302` to `after_sign_in_path_for` (`/landing` in the Dummy app) with the alert
`Nope`; with a same-host `Referer` (`http://www.example.com/page`) it goes back there; another host's
Referer (`https://evil.example/x`) is ignored. Fixed in 3.7.0
([#15](https://github.com/gabrieletassoni/thecore_ui_commons/issues/15)): before it, the user was sent
to `/`, which sent them back to the stored denied page with `You are already signed in.`, in a loop.

**UIC-028 The page asked for is remembered for after sign-in.** Given a `GET` HTML request to a
non-Devise controller (`/info/swagger/v2?a=1`), then `session["user_return_to"]` becomes
`/info/swagger/v2?a=1`; an XHR `GET`, a non-`GET`, a request a Devise controller handles
(`/users/sign_in`) or a JSON request (`.json` or `Accept: application/json`) stores nothing. Devise
keeps only the path and query: a location `//evil.example/x?y=1` is stored as `/x?y=1`,
`https://evil.example/x` as `/x` (no open redirect).

**UIC-029 The concern's helpers are not actions.** Given `InfoController`, then its `action_methods` are
`["swagger"]`: `storable_location?`, `store_user_location!` and the access-denied handler are private.
Fixed in 3.7.0 ([#16](https://github.com/gabrieletassoni/thecore_ui_commons/issues/16)): before it, the
two helpers were public action methods of every inheriting controller (thecore_ui_rails_admin's
`after_sign_in_path_for` still is: thecore_ui_rails_admin#45).

**UIC-031 The include survives a reload.** Given development with reloading, when
`Rails.application.reloader.reload!`, then `ApplicationController` includes the concern again (it is
included in `config.to_prepare`). Fixed in 3.7.0
([#16](https://github.com/gabrieletassoni/thecore_ui_commons/issues/16)): before it, the include ran
once in `after_initialize`, so a reload dropped it until the server restarted (thecore_ui_rails_admin's
own concern still does: thecore_ui_rails_admin#46).

## OmniAuth request-phase CSRF

`require "omniauth/rails_csrf_protection"` (`lib/thecore_ui_commons.rb`) and the gemspec dependency
`omniauth-rails_csrf_protection ~> 2.0` (since 3.7.0, [#18](https://github.com/gabrieletassoni/thecore_ui_commons/issues/18); 2.0.1 in every host): OmniAuth's request phase
(`POST /users/auth/:provider`) checks the Rails CSRF token and refuses `GET`. The OAuth flow itself is
thecore_auth_commons' (AUTH OAuth seam).

Callers outside this gem: thecore_auth_commons' OAuth sign-in in every host with Entra ID or Google
variables; its `test/omniauth_request_methods_test.rb` states that it relies on this gem for the check.

| id | risk | status | test |
| --- | --- | --- | --- |
| UIC-032 | security | confirmed | `test/integration/omniauth_csrf_test.rb` |
| UIC-033 | security | confirmed | `test/integration/omniauth_csrf_test.rb` |
| UIC-034 | host contract | confirmed | `test/integration/omniauth_csrf_test.rb` |

**UIC-032 Only POST starts OAuth.** Given the app booted, then `OmniAuth.config.allowed_request_methods`
is `[:post]` and `OmniAuth.config.request_validation_phase` is an
`OmniAuth::RailsCsrfProtection::TokenVerifier`.

**UIC-033 The request phase checks the CSRF token.** Given forgery protection on, when the request
phase validates a `POST /auth/developer` without an authenticity token, then
`ActionController::InvalidAuthenticityToken`; with the session's `_csrf_token` as `authenticity_token`,
it passes.

**UIC-034 Loading the verifier keeps the app's CSRF settings and boots clean.** Given the app's
`load_defaults`, then after the verifier is loaded `ActionController::Base.per_form_csrf_tokens` and
`forgery_protection_origin_check` are still true, and `bin/rails runner` prints no
`ActiveSupport::Configurable is deprecated`.

## File upload to the importer folder

Removed in 3.7.0 ([#20](https://github.com/gabrieletassoni/thecore_ui_commons/issues/20)):
`ThecoreUiCommons.save_files` and the partial `thecore_utils/_drag_drop_uploader` had no caller
(thecore-example-items-importer has its own `save_files`, drop zone and settings) and were unsafe as
written. Their entries UIC-035..UIC-039 were deleted with the code; the ids are not reused.

## ECharts helpers

Moved to mysensor in 3.7.0 ([#21](https://github.com/gabrieletassoni/thecore_ui_commons/issues/21), mysensor
3.4.0, private ticket 7152): `Echarts::Speedometer`, `Vector`, `MultipleVectors`, `Binary` and `BinarySeries`
had mysensor as their only caller and now live in its `lib/mysensor/echarts` (its entries IOT-001..IOT-008,
with the maintainer's fixes of 2026-12-13); `Echarts::Map` had no caller and was deleted. The entries
UIC-040..UIC-047 were deleted with the code; the ids are not reused. ECharts itself stays on every
RailsAdmin page through `thecore_ui_commons.js` (UIC-049).

## Assets and shared views

The rest of the front end shipped here. The precompile list (`config/initializers/assets.rb`) and
Sprockets' `export_concurrent = false` (`config/initializers/application_config.rb`);
`app/assets/javascripts/thecore_ui_commons.js` (requires rails_charts' `echarts.min.js` and
`echarts/theme/dark.js`), `app/assets/stylesheets/thecore_ui_commons.scss` (empty, "override in your
engine"), `thecore_ui_commons/variables.scss`, `thecore_ui_commons/alerts.scss`, the images `logo.svg`
and `app_logo.svg`; the Swagger page's own `thecore_ui_commons/swagger.{js,scss}` are UIC-006's.

Removed in 3.7.0 ([#22](https://github.com/gabrieletassoni/thecore_ui_commons/issues/22)), no consumer
anywhere: the Kaminari default-theme partials (`app/views/kaminari/*`), the mailer layouts
(`layouts/mailer.*`, shadowed by every host's and Dummy app's own), `contact_mailer/contact_message`
with `ThecoreHelper#line_break`, and the unlinked `manifest.json`, `browserconfig.xml` and
`app/active_job_monitor.js`. Their entries UIC-053..UIC-057 were deleted with the files; the ids are
not reused.

Callers outside this gem: thecore_ui_rails_admin's `app/assets/javascripts/rails_admin/custom/ui.js.erb:1`
(`//= require 'thecore_ui_commons'`: ECharts on every RailsAdmin page, which mysensor's chart scripts and
thecore_tracker_models' rails_charts helpers rely on), its `rails_admin/custom/theming.scss:17,20`
(imports `thecore_ui_commons` and `thecore_ui_commons/alerts`), `variables.scss:19`, `dashboard.scss:1`
and `devise/custom/sessions.scss:1` (import the variables); thecore-example-overrides'
`rails_admin/custom/thecore/theming.scss:2` (imports the variables); the hosts' own `app_logo.svg`
(UIRA-046). 

| id | risk | status | test |
| --- | --- | --- | --- |
| UIC-048 | host contract | confirmed | `test/assets_test.rb` |
| UIC-049 | host contract | confirmed | `test/assets_test.rb` |
| UIC-050 | host contract | confirmed | `test/assets_test.rb` |
| UIC-051 | other | confirmed | `test/assets_test.rb` |
| UIC-052 | host contract | confirmed | `test/assets_test.rb` |

**UIC-048 The precompile list.** Given the host's Sprockets, then `app_logo.svg`, `logo.svg`,
`devise/sessions.css`, `devise/sessions.js`, `thecore_ui_commons.js`, `thecore_ui_commons.css`,
`thecore_ui_commons/variables.css`, `thecore_ui_commons/swagger.css` and `thecore_ui_commons/swagger.js`
are added to `config.assets.precompile`, each resolves, each CSS one compiles under sassc's compressor
(the hosts' production `css_compressor`), and the environment's `export_concurrent` is `false`.

**UIC-049 The shared manifests.** Given the asset pipeline, then `thecore_ui_commons.js` is rails_charts'
`echarts.min.js` followed by `echarts/theme/dark.js` (over 1 MB, starting with the Apache licence
header), and `thecore_ui_commons.css` is empty; a host or ATOM file with the same name earlier on the
asset path replaces either. ECharts stays global on every RailsAdmin page (maintainer, 2026-12-13):
mysensor's and the tracker charts need it.

**UIC-050 The colour variables.** Given an SCSS file importing `thecore_ui_commons/variables`, then
it gets, each `!default` (so a value set before the import wins: `$primary: red` stays `red`):
`$primary #2e5670`, `$body-bg #fff`, `$background #f1f1f1`, `$shadows #1c3444`, `$text-highlight
#fad23c`, `$neutral #999999`, `$success #37BC9B`, `$info #ebebeb`, `$warning #F6BB42`, `$danger
#E9573F`, and the derived `$element*`, `$gray-*`, `$brand-*`, `$text*`, `$link*`
(`$link-hover-decoration underline`); compiled alone it is empty CSS.

**UIC-051 Alert placement.** Given `thecore_ui_commons/alerts`, then `.alert` sits at the bottom
right (`bottom 3.3em`, `right 2.5em`, `z-index 9999`, `border-radius 2em`, all `!important`) and fades
from opacity 1 to 0 over 5 s (`hideMe`) after a 2 s delay, staying in the page.

**UIC-052 Default logos.** Given no host override, then `logo.svg` and `app_logo.svg` are the same
Thecore SVG (533,498 bytes), both kept (maintainer, 2026-12-13); a host's own `app_logo.svg` replaces
the latter on the sign-in page (UIC-022) and in RailsAdmin (UIRA-046).

## Translations

`config/locales/{en,it}.yml` and `{en,it}.ra_settings.yml`, loaded into every host (engine locales load
after the framework's, before the host's own).

Callers outside this gem: `admin.settings.label` (thecore_ui_rails_admin's `concern_settings.rb`,
`concern_target.rb`, `concern_role.rb`, `concern_ldap_server.rb`, `concern_action.rb`,
`concern_permission.rb`, `concern_predicate.rb`, `concern_role_user.rb`, `concern_permission_role.rb`,
`concern_user.rb`; myapp's `rails_admin/office.rb`, `rails_admin/team.rb`), `admin.settings.registries`
(thecore-example-items-common `rails_admin/item.rb`), `admin.settings.advanced` (thecore-example-items-importer
`rails_admin/import_file.rb`); RailsAdmin's label of `ThecoreSettings::Setting`; the importer keys,
also defined by thecore-example-items-importer (whose values win in MyApp ACME), and `loading` in several
spot ATOMs' views. In 3.7.0 ([#23](https://github.com/gabrieletassoni/thecore_ui_commons/issues/23)) the
`errors.messages.invalid` override, both `simple_form` locale files and every key with no caller were
removed (grep of the ten hosts, MyApp ACME, the ATOM checkouts and the Thecore gems in the hosts'
bundles, 2026-12-13).

| id | risk | status | test |
| --- | --- | --- | --- |
| UIC-058 | host contract | confirmed | `test/translations_test.rb` |
| UIC-059 | host contract | confirmed | `test/translations_test.rb` |
| UIC-060 | host contract | confirmed | `test/translations_test.rb` |
| UIC-061 | other | confirmed | `test/translations_test.rb` |
| UIC-062 | other | confirmed | `test/translations_test.rb` |

**UIC-058 RailsAdmin settings navigation labels.** Given the locale `en`, then `admin.settings.label`
`Settings`, `admin.settings.advanced` `Advanced`, `admin.settings.registries` `Registries`,
`admin.settings.operations` `Operations`; in `it` `Impostazioni`, `Avanzate`, `Anagrafiche`,
`Operatività`. Fixed in 3.7.0 ([#23](https://github.com/gabrieletassoni/thecore_ui_commons/issues/23)):
before it, the gem also defined `admin.actions.charts` (`menu: Analisys`), `admin.links.label` and
`admin.tools.label`, which nothing reads.

**UIC-059 The generic invalid message is Rails' own.** Given a `User` with email `bad`, when validated,
then no message reads `Invalid characters`: `I18n.t("errors.messages.invalid")` is Rails' `is invalid`
in `en` and rails-i18n's wording in `it`. Fixed in 3.7.0
([#23](https://github.com/gabrieletassoni/thecore_ui_commons/issues/23)): before it, this gem replaced it
for every model of every host with `Invalid characters` / `contiene caratteri non validi`.

**UIC-060 The settings model's name.** Given `ThecoreSettings::Setting.model_name.human`, then
`Configurations` in `en` and `Configurazioni` in `it` (MyApp ACME too). No flat `settings` or
`master_data` key: `settings` is thecore_settings' own tree (`settings.namespaces`, `settings.names`).
Fixed in 3.7.0 ([#23](https://github.com/gabrieletassoni/thecore_ui_commons/issues/23)): before it, the
gem also defined `settings` `Settings`/`Impostazioni` (a string that could replace thecore_settings'
Italian tree, depending on load order) and `master_data`, which nothing reads.

**UIC-061 No simple_form keys.** Given `en` or `it`, then `simple_form` is missing (no host bundles
simple_form). Fixed in 3.7.0 ([#23](https://github.com/gabrieletassoni/thecore_ui_commons/issues/23)):
before it, `{en,it}.simple_form.yml` defined them, the Italian `yes` / `no` read as YAML booleans.

**UIC-062 The importer keys stay, nothing else.** Given `en`, then `file_upload`,
`file_upload_subtitle`, `please_drag_and_drop_here`, `run_import`, `loading` and `import_success` keep
the values in `config/locales/{en,it}.yml` (thecore-example-items-importer defines its own for all but
`loading`, which several spot ATOMs' views use), and `advanced`, `contact`, `current_user`,
`dashboard`, `devise.omniauth.labels`, `devise.sessions.new.*`, `dont_leve_or_drag_here`, `hello`,
`main_records`, `manage`, `sign_out`, `tiered_times` are missing in both locales. Fixed in 3.7.0
([#23](https://github.com/gabrieletassoni/thecore_ui_commons/issues/23)): before it, the gem defined
them all with no caller (`tiered_times` lost its last one with thecore_backend_commons 3.19.0).

## Engine wiring and dependencies

What loading the gem does to the host. `lib/thecore_ui_commons.rb` (requires thecore_backend_commons,
rails_charts, omniauth/rails_csrf_protection, the engine; Version Discovery); the gemspec;
`config/initializers/helper_charts.rb` (`Helpers::ChartsHelper`, an empty module included into
`ActionView` with `ActiveSupport.on_load(:action_view)`); `config/initializers/application_config.rb`
(`filter_parameters += [:password]`, Sprockets' `export_concurrent`). Internal: `engine.rb` (the
`after_routes_loaded` hook of UIC-004), `version.rb`, the empty rake file.

Callers outside this gem: `Helpers::ChartsHelper` is reopened by myshop_models
(`config/initializers/charts_helper.rb`, the `charts_high_*` / `charts_medium_*` methods that
myshop_charts' `rails_admin/main/analytics.html.erb` draws) and thecore_tracker_models
(`config/initializers/charts_helper.rb`), both using rails_charts' helpers; thecore_tracker_models
declares rails_charts itself since 3.1.7 (private ticket 7153), myshop_models still gets it from this gem.

Removed in 3.7.0 ([#18](https://github.com/gabrieletassoni/thecore_ui_commons/issues/18),
[#19](https://github.com/gabrieletassoni/thecore_ui_commons/issues/19)): the haml, haml-rails and
groupdate dependencies (myshop_charts, groupdate's only user, declares it); the empty
`Abilities::ThecoreUiCommons` (UIC-064; thecore_auth_commons merges whatever `Abilities::*` exist);
`config/initializers/add_to_db_migrations.rb`, which added a missing `db/migrate` folder to the host's
migration paths (UIC-066); the `puts` printed at every boot (UIC-067); the commented demo charts of
`Helpers::ChartsHelper`. Those ids are not reused.

| id | risk | status | test |
| --- | --- | --- | --- |
| UIC-063 | host contract | confirmed | `test/engine_wiring_test.rb` |
| UIC-065 | security | confirmed | `test/engine_wiring_test.rb` |
| UIC-068 | host contract | confirmed | `test/gemspec_test.rb` |

**UIC-063 The charts helper extension point.** Given the app booted, then `ActionView::Base` includes
`Helpers::ChartsHelper`, which defines no method here; a method an ATOM adds to `Helpers::ChartsHelper`
is callable from every view, together with rails_charts' helpers (`area_chart` is defined on
`ActionView::Base`). Loading the gem adds nothing else: no `Abilities::` constant, no migration path,
no output at boot.

**UIC-065 Passwords are filtered from logs.** Given the app booted, then
`Rails.application.config.filter_parameters` includes `:password` (`config/initializers/application_config.rb`):
`password` and `user[password]` are logged as `[FILTERED]`.

**UIC-068 The dependency closure.** Given the gemspec, then the runtime dependencies are exactly
`rails >= 8.1, < 8.2`, `thecore_backend_commons ~> 3.0`, `thecore_auth_commons ~> 3.7, >= 3.7.1`,
`omniauth-rails_csrf_protection ~> 2.0` and `rails_charts ~> 1.0`; `required_ruby_version` is
`>= 3.3`, `changelog_uri` points to `release/3`, the licence is `MIT` with `LICENSE` among the files, and
the vendored Swagger UI (`vendor/swagger-ui/*`) is packaged. Fixed in 3.7.0
([#18](https://github.com/gabrieletassoni/thecore_ui_commons/issues/18)): before it, the gem also
depended on `haml ~> 6.0`, `haml-rails ~> 2.1` and `groupdate ~> 6.0` (none used here), allowed
`omniauth-rails_csrf_protection` 1.x and any `rails_charts`, and had no Ruby requirement. A host or ATOM
that uses groupdate declares it itself (myshop_charts does); thecore_tracker_models declares
rails_charts since 3.1.7.

## Seeds

Removed in 3.7.0 ([#20](https://github.com/gabrieletassoni/thecore_ui_commons/issues/20)): this gem's
`db/seeds.rb` seeded `importer.import_from_folder` and `importer.extension`, which only the deleted
`save_files` read here; thecore-example-items-importer seeds its own. Rows already in a host stay
untouched. The entry UIC-069 was deleted with the file; the id is not reused. This gem has no seeds.

## Optional integrations

Every guard on a constant outside the gemspec's dependency closure, classified at the ATOM test
standard adoption (thecore_ui_commons#9, 2026-12-06) per thecore ADR 0014, extended by the full draft
of 2026-12-13.

| guard | seam | kind | action |
| --- | --- | --- | --- |
| `config/initializers/assets.rb` `Rails.application.config.assets` (unguarded: Sprockets, not a dependency) and the sign-in layout's SCSS (`app/assets/stylesheets/devise`) | Assets and shared views, Sign-in routes and layout | C | host contract: the host's asset pipeline (Sprockets + sassc-rails, which the hosts run for RailsAdmin); the Dummy app gets them from the Gemfile's dev/test gems `sprockets-rails` and `sassc-rails` and `test/dummy/app/assets/config/manifest.js` |
| `config/initializers/application_config.rb:5` `Rails.application.config.assets.configure` (unguarded) | Assets and shared views | C | the same host contract as the row above (UIC-048); thecore_backend_commons guards its own with `respond_to?(:assets)` (BC-070), this gem needs no guard because its sign-in layout needs Sprockets anyway |
| `config/initializers/after_initialize.rb` `ApplicationController` (unguarded) | Common ApplicationController | C | host contract: the host's `ApplicationController` (this engine's `app/controllers/application_controller.rb` when the host has none), into which `ConcernCommonApplicationController` is included (UIC-024); the Dummy app's `test/dummy/app/controllers/application_controller.rb`, with an `after_sign_in_path_for` stub (UIC-019, UIC-027) |
| `app/views/layouts/devise/sessions.html.erb:27` `Rails.root.join("version").existence` | Sign-in routes and layout | C | host contract: the host's `version` file; present and absent cases are UIC-015 |
| `app/assets/stylesheets/devise/sessions.scss:205` `@import '/devise/custom/sessions'` (an empty default here) | Sign-in routes and layout | B | extension point with a default: thecore_ui_rails_admin's `devise/custom/sessions.scss` wins on the asset path (UIC-021, probed in MyApp ACME); each side tests its half |
| `config/initializers/helper_charts.rb:48` `Helpers::ChartsHelper` (empty module included in ActionView) | Engine wiring and dependencies | B | extension point with an empty default, reopened by myshop_models and thecore_tracker_models (UIC-063); this gem tests the inclusion, each ATOM its charts |
| `config/routes.rb` `ThecoreAuthCommons.respond_to?(:oauth_vars?)`, until 3.5 | Sign-in routes and layout | D | dead branch: `oauth_vars?` exists since thecore_auth_commons 3.5.2 and the gemspec requires `>= 3.7.1`; the probe was deleted at the adoption, `ThecoreAuthCommons.oauth_vars?` alone decides the OmniAuth callbacks controller |

Not integrations: the Swagger version discovery reads the host's routes (`api/vN/info/swagger`, drawn
by model_driven_api when the host loads it, ADR 0003) and names no constant of it: with no such
route the list is empty. Swagger UI is vendored JS and CSS (no Ruby constant, UIC-006). `ThecoreSettings::Setting` in `ThecoreHelper#thecore_app_name` (UIC-014) is thecore_settings, inside the
dependency closure (via thecore_backend_commons). `Users::SessionsController`
and `Users::OmniauthCallbacksController` (routes), `CanCan::*`, Devise and Kaminari (required by
thecore_auth_commons) are in the closure too. The Dummy
app's Gemfile adds only `pg`, `minitest`, `minitest-reporters` and the asset host contract
(`sprockets-rails`, `sassc-rails`): no shipped Ruby code needs a gem missing from the gemspec. `haml`, `haml-rails` and `groupdate`, declared but unused here, were dropped in 3.7.0 ([#18](https://github.com/gabrieletassoni/thecore_ui_commons/issues/18)). The
ECharts helpers moved to mysensor, their only consumer (ADR 0014 kind A in spirit, #21).
