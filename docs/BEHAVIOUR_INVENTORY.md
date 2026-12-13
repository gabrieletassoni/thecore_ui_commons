# Behaviour inventory: thecore_ui_commons

- **ATOM**: thecore_ui_commons, release line 3 (3.6.0)
- **Last full audit**: none (full draft 2026-12-13, to confirm)
- **Seams**: [Swagger version discovery and Swagger UI page](#swagger-version-discovery-and-swagger-ui-page) · [Sign-in routes and layout](#sign-in-routes-and-layout) · [Common ApplicationController](#common-applicationcontroller) · [OmniAuth request-phase CSRF](#omniauth-request-phase-csrf) · [File upload to the importer folder](#file-upload-to-the-importer-folder) · [ECharts helpers](#echarts-helpers) · [Assets and shared views](#assets-and-shared-views) · [Translations](#translations) · [Engine wiring and dependencies](#engine-wiring-and-dependencies) · [Seeds](#seeds)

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
(an empty, non-isolated engine), the empty rake file `lib/tasks/thecore_ui_commons_tasks.rake` (no
task) and `app/views/.keep` are internal to Engine wiring. This gem vendors no third-party JS or CSS:
ECharts comes from rails_charts' assets and Swagger UI from cdnjs at page load.

Values below come from probes in the Dummy app on PostgreSQL on 2026-12-13 (a scratch test, deleted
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
Swagger UI 3.19.5 (CSS and two scripts) is loaded from `cdnjs.cloudflare.com` by the browser, with no
`integrity` attribute; it is not shipped. `InfoController < ApplicationController`, so the [Common
ApplicationController](#common-applicationcontroller) applies (its stored location, UIC-028).

Callers outside this gem: model_driven_api draws `api/v3/info/swagger` and `api/v2/info/swagger`
(`config/routes.rb:24,73`), so the live discovery in MyApp ACME answers `["v2", "v3"]`; people and
frontend developers open `/info/swagger` in every host. No code outside this gem calls
`swagger_api_versions` or `scan_swagger_routes`. ADR 0002 (startup scan in `after_initialize`) and
ADR 0003 (no model_driven_api dependency) apply; the startup scan was replaced by a scan per call in
`00865f1` (2026-06-09), see open question 1.

| id | risk | status | test |
| --- | --- | --- | --- |
| UIC-001 | host contract | proposed | existing, not id-named: `test/thecore_ui_commons_test.rb` |
| UIC-002 | other | proposed | existing, not id-named: `test/thecore_ui_commons_test.rb` |
| UIC-003 | other | proposed | |
| UIC-004 | other | proposed | |
| UIC-005 | host contract | proposed | existing, not id-named: `test/integration/swagger_test.rb` |
| UIC-006 | host contract | proposed | existing, not id-named: `test/integration/swagger_test.rb` |
| UIC-007 | security | proposed | existing, not id-named: `test/integration/swagger_test.rb` |
| UIC-008 | security | proposed | |
| UIC-009 | other | proposed | |
| UIC-010 | other | proposed | existing, not id-named: `test/integration/swagger_test.rb` |

**Open questions**

1. UIC-004, the route scan runs again on every call (every page view); the "set" value is only the
   override a test writes. CLAUDE.md, GLOSSARY.md, README.md and ADR 0002 still say "scanned once at
   startup in `after_initialize`", which `00865f1` removed (probably because Rails 8 loads routes
   lazily, so an `after_initialize` scan can see none). Options: (a) keep the scan per call and fix
   the docs and ADR 0002; **(b) ★ recommended**: scan lazily once, memoise the result, and clear the
   memo when the routes are reloaded (`ActiveSupport.on_load(:after_routes_loaded)`), docs and ADR
   updated; (c) go back to `after_initialize`.
2. UIC-005, `/info/swagger` always redirects to `v2`, even when the host has only `v3` (or nothing).
   Options: (a) keep `v2`; **(b) ★ recommended**: the highest discovered version, `v2` when none is
   discovered; (c) the lowest discovered version.
3. UIC-005, `/info/swagger.json` (any format suffix) redirects to the nonsense
   `/info/swagger.json/v2`. Options: **(a) ★ recommended**: draw the redirect with `format: false`,
   so `/info/swagger.json` answers 404; (b) keep.
4. UIC-007, any version renders the page with `200`, also one no route serves (`v99`, `V2`, an empty
   one giving `/api//info/swagger.json`); Swagger UI then shows a fetch error. Options: (a) keep;
   **(b) ★ recommended**: `404` when the stripped version is blank or not among the discovered
   versions (when discovery found at least one); (c) redirect such requests to `/info/swagger`.
5. UIC-006 / UIC-008, the spec URL handed to Swagger UI is absolute, built from the request's Host
   (or `X-Forwarded-Host`) header and always with an explicit port (`:80`, `:443`). A forged header
   only changes the page that request gets (cache poisoning at most), but behind a TLS-terminating
   proxy without forwarded headers it yields `http://…:80`. Options: (a) keep; **(b) ★ recommended**:
   a path-only URL, `"#{RAILS_RELATIVE_URL_ROOT}/api/<version>/info/swagger.json"` (same origin,
   no header trusted, no port); (c) `request.base_url` (drops default ports, still header-derived).
6. UIC-006, Swagger UI 3.19.5 (2018) is fetched from cdnjs without Subresource Integrity, on a public
   page. Releases before 3.23.11 and before 4.1.3 carry published advisories (CSS injection; the
   spec URL read from the page's `?url=` / `?configUrl=` query, usable for spoofing and DOM XSS), and
   on-premises customer LANs without Internet (ACME production) get a blank page. Options: (a) keep;
   (b) pin a current Swagger UI 5.x on cdnjs with `integrity` + `crossorigin` and
   `queryConfigEnabled: false`; **(c) ★ recommended**: vendor a current Swagger UI 5.x (Apache-2.0)
   into the gem's assets and serve it through Sprockets, `queryConfigEnabled: false`, so it works
   offline and under a strict CSP; (d) drop the page and point to the JSON only.
7. UIC-006, the page needs no sign-in (the JSON's own protection is model_driven_api's). Options:
   **(a) ★ recommended**: keep public, it is documentation of a public API; (b) require a signed-in
   user (`authenticate_user!`); (c) public only outside production, or behind a setting.
8. UIC-003, the scan regex is unanchored and versions are compared as strings: a route
   `/x/api/v1/info/swagger_other` counts as `v1`, and `v01` and `v1` both appear. Options: (a) keep;
   **(b) ★ recommended**: match only paths ending in `/api/vN/info/swagger` (optionally
   `(.:format)`), and keep one entry per version number.

**UIC-001 Version discovery reads the host's routes.** Given routes whose paths are
`/api/v2/info/swagger(.:format)`, `/api/v3/info/swagger(.:format)`, `/api/v2/users(.:format)` and
`/info/swagger/v2(.:format)`, when `ThecoreUiCommons.scan_swagger_routes(routes)`, then
`["v2", "v3"]`. In MyApp ACME (model_driven_api routes), `ThecoreUiCommons.swagger_api_versions` is
`["v2", "v3"]`.

**UIC-002 Versions sort by number.** Given swagger routes for `v10`, `v2`, `v9`, when scanned, then
`["v2", "v9", "v10"]`.

**UIC-003 Loose matching.** Given the paths `/api/v2/info/swagger(.:format)`,
`/api/v2/info/swagger.json`, `/x/api/v1/info/swagger_other`, `/api/vx/info/swagger` and
`/api/v01/info/swagger`, when scanned, then `["v1", "v01", "v2"]`: a duplicate version appears once,
any path merely containing `/api/vN/info/swagger` counts, `vx` is ignored, and `v01` / `v1` are two
versions of equal rank in input order.

**UIC-004 No swagger route, and no caching.** Given a host with no `api/vN/info/swagger` route (the
Dummy app), when `ThecoreUiCommons.swagger_api_versions`, then `[]`. The value is computed from
`Rails.application.routes` on every call (the instance variable stays `nil`); after
`swagger_api_versions = ["v2", "v3"]` that list is returned until it is set back to `nil`.

**UIC-005 The bare page redirects to v2.** Given any host, when `GET /info/swagger`, `/info/swagger/`
or `/info/swagger?x=1`, then `301` to `http://www.example.com/info/swagger/v2` (the query is dropped);
`GET /info/swagger.json` answers `301` to `/info/swagger.json/v2`. The redirect keeps the request's
own path prefix (read only for `RAILS_RELATIVE_URL_ROOT`).

**UIC-006 The Swagger UI page.** Given any version segment, when `GET /info/swagger/v99` with no
session, then `200` HTML in the `swagger` layout (no doctype, no Bootstrap or jQuery): the Swagger UI
3.19.5 CSS and `swagger-ui-bundle.js` / `swagger-ui-standalone-preset.js` from
`https://cdnjs.cloudflare.com/ajax/libs/swagger-ui/3.19.5/`, a `#swagger-ui` element, and
`SwaggerUIBundle({url: 'http://www.example.com:80/api/v99/info/swagger.json', dom_id: '#swagger-ui',
deepLinking: true, …, layout: 'StandaloneLayout'})`. The URL is
`<scheme>://<host>:<port><RAILS_RELATIVE_URL_ROOT>/api/<version>/info/swagger.json`, the port always
written (`https://www.example.com:443/…` over HTTPS); with `RAILS_RELATIVE_URL_ROOT=/backend` it is
`https://www.example.com:443/backend/api/v2/info/swagger.json` (read at each request).

**UIC-007 The version segment is stripped to letters and digits.** Given the path
`/info/swagger/v2%3Cscript%3E`, when requested, then `200` and the spec URL ends in
`/api/v2script/info/swagger.json` (no `<script>` in the page); `/info/swagger/%20` gives
`/api//info/swagger.json`; `/info/swagger/V2` keeps `V2`. Any version, known or not, answers `200`.

**UIC-008 The spec URL's host comes from the request headers.** Given `GET /info/swagger/v2` with
`Host: evil.example`, then the spec URL is `…://evil.example:443/api/v2/info/swagger.json`; with
`X-Forwarded-Host: fwd.example`, `…://fwd.example:443/…` (Rails' `request.host`; no host
allow-list in the test environment).

**UIC-009 Only HTML.** Given `GET /info/swagger/v2.json`, then `406` (no JSON template).

**UIC-010 The Version Nav Banner.** Given discovered versions `["v2", "v3"]`, when
`GET /info/swagger/v3`, then above `#swagger-ui` a `div#version-nav` with `API version:`, a link
`<a href="/info/swagger/v2">v2</a>` and the current one as `<a href="#" class="current">v3</a>`
(each link is the request path with its last segment replaced); for `/info/swagger/v9` both are links
and none is current. With zero or one version there is no banner.

## Sign-in routes and layout

The browser sign-in page every host shows at `/`. `config/routes.rb:1-14` (`devise_for :users` with
`sessions: "users/sessions"` and, when `ThecoreAuthCommons.oauth_vars?` at boot,
`omniauth_callbacks: "users/omniauth_callbacks"`, plus `root to: "devise/sessions#new"`, all inside
`scope ENV.fetch("RAILS_RELATIVE_URL_ROOT", "/")`); the layout `app/views/layouts/devise/sessions.html.erb`
(picked by Rails' layout lookup for every `Devise::SessionsController` subclass) with the partials
`layouts/_head`, `layouts/_logos`, `layouts/_footer`, `shared/_flash`; `ThecoreHelper#bootstrap_class_for`
(`app/helpers/thecore_helper.rb:2-4`); the assets `devise/sessions.css` (`app/assets/stylesheets/devise/sessions.scss`
with `thecore_ui_commons/variables`, `thecore_ui_commons/alerts` and the empty extension point
`devise/custom/sessions.scss`) and `devise/sessions.js`. The form itself comes from the host (devise-i18n's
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
| UIC-011 | host contract | proposed | |
| UIC-012 | host contract | proposed | |
| UIC-013 | host contract | proposed | |
| UIC-014 | other | proposed | |
| UIC-015 | other | proposed | |
| UIC-016 | security | proposed | |
| UIC-017 | other | proposed | |
| UIC-018 | security | proposed | existing, not id-named: `test/integration/locked_user_sign_in_test.rb` |
| UIC-019 | host contract | proposed | |
| UIC-020 | other | proposed | |
| UIC-021 | host contract | proposed | |
| UIC-022 | host contract | proposed | |
| UIC-023 | other | proposed | |

**Open questions**

1. UIC-014, the page title is the setting `main.app_name`, else blank (`<title></title>`); `"Thecore"`
   appears only when reading the setting raises, and `ENV["APP_NAME"]` is ignored. RailsAdmin's name
   (UIRA-039) is setting → `APP_NAME` → `"Thecore"`. Options: (a) keep; **(b) ★ recommended**: the
   same chain as UIRA-039 (setting, else `APP_NAME`, else `Thecore`, an unreadable setting counting as
   missing); (c) always `Thecore`.
2. UIC-015, the content of the host's `version` file is printed on the public sign-in page.
   Options: **(a) ★ recommended**: keep (every host already publishes its version at the public
   `GET /api/v2/info/version`, and support reads it from the page); (b) show it only to signed-in
   users (the sign-in page has none, so effectively drop it); (c) drop it.
3. UIC-020, the `mobile-web-app-capable` meta tag's `name` carries about 2,900 trailing spaces, so
   browsers never recognise it. Options: **(a) ★ recommended**: fix the name; (b) drop the tag.
4. UIC-016, each flash has a Bootstrap 5 close button (`data-bs-dismiss="alert"`) but the sign-in
   layout loads no Bootstrap JS: the button does nothing (the alert fades by CSS anyway, UIC-051).
   Options: (a) keep; **(b) ★ recommended**: drop the button; (c) add a few lines of inline JS that
   remove the alert on click.
5. UIC-023, `devise/sessions.js` only logs `I'm in login form` to the console of every visitor.
   Options: **(a) ★ recommended**: keep the file as an empty extension point (no log); (b) drop the
   file and its `javascript_include_tag`; (c) keep the log.
6. UIC-011, `/` is routed to Devise's own `Devise::SessionsController#new`, `/users/sign_in` to
   thecore_auth_commons' `Users::SessionsController#new`: today they render the same page, but a
   change to `Users::SessionsController#new` would not reach `/`. Options: **(a) ★ recommended**:
   route `/` to `users/sessions#new`; (b) keep.
7. UIC-019, a signed-in user opening `/` is sent to `after_sign_in_path_for`; without a host
   override (the Dummy app) that is `/` itself, a redirect loop. Options: **(a) ★ recommended**: keep
   it a host contract (thecore_ui_rails_admin provides the override in every host), with a Dummy stub
   when the entry is tested; (b) this gem defines a default `after_sign_in_path_for` that never
   answers `/`.

**UIC-011 The sign-in routes.** Given the Dummy app (no OAuth variables), when its routes are listed,
then `GET /users/sign_in` → `users/sessions#new`, `POST /users/sign_in` → `users/sessions#create`,
`DELETE /users/sign_out` → `users/sessions#destroy` and `GET /` → `devise/sessions#new`; no password,
registration or unlock routes (the `User` Devise modules are thecore_auth_commons'). All are inside
the `RAILS_RELATIVE_URL_ROOT` scope read at boot (read only).

**UIC-012 OAuth callbacks go to thecore_auth_commons.** Given `ThecoreAuthCommons.oauth_vars?` true
at boot (`ENTRA_CLIENT_ID` + `ENTRA_CLIENT_SECRET` + `ENTRA_TENANT_ID`, or `GOOGLE_CLIENT_ID` +
`GOOGLE_CLIENT_SECRET`), then `devise_for` routes the OmniAuth callbacks to
`users/omniauth_callbacks`; otherwise no callback controller is named. Read only: the providers are
fixed when `User` loads, so setting the variables after boot and reloading the routes draws no
`/users/auth/*` route (probed).

**UIC-013 The sign-in layout.** Given no session, when `GET /` or `GET /users/sign_in`, then `200` in
the `devise/sessions` layout: `<html lang="en">` (the current locale), the `_head` partial (charset,
viewport, title, SVG icon `app_logo.svg`, `turbo-cache-control` `no-cache`, `theme-color` `#3b4e59`,
`csrf_meta_tags`, rendered when forgery protection is on), `devise/sessions.css` (media all,
`data-turbo-track="reload"`) and `devise/sessions.js` (deferred), an `apple-touch-icon` link to
`logo.svg` (in the body), the flashes (UIC-016), `div.logos` with `_logos`, the host's form inside
`div.login-methods`, `_footer`, and `div#appversion` (UIC-015).

**UIC-014 The page title.** Given the setting `main.app_name` = `SetApp`, then `<title>SetApp</title>`;
given no such setting (also with `APP_NAME=EnvApp`), then `<title></title>`
(`Settings.app_name` is `""`); `Thecore` only when reading the setting raises (read only).

**UIC-015 The app version on the page.** Given a file `version` at the host's root containing
`3.9.9\n`, then `<div id="appversion">3.9.9\n</div>`; without the file the div is empty.

**UIC-016 Flash messages.** Given a flash `alert` `<i>x</i>`, when `shared/_flash` renders, then
`<div class="alert alert-danger alert-dismissible">&lt;i&gt;x&lt;/i&gt;<button type="button"
class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button></div>` (escaped), one div per
flash. A wrong password on the form answers `401` with `Invalid credentials or password.` in such an
`alert-danger` div.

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
`You are already signed in.`; in the Dummy app (no override) that is `http://www.example.com/`, a loop.
In every host thecore_ui_rails_admin's override (UIRA-038) answers the stored page or a RailsAdmin
root action.

**UIC-020 The mobile web-app meta tag.** Given the sign-in page, then the `_head` partial writes
`<meta name="mobile-web-app-capable` followed by 2,917 characters of spaces up to the closing quote,
`content="yes">`.

**UIC-021 The sign-in stylesheet and its extension point.** Given the host's asset pipeline, when
`devise/sessions.css` compiles, then it holds the variables (UIC-050), the alert placement (UIC-051),
this gem's sign-in rules (gradient body, centred `.contained` box 30vw, `#footer`, `#appversion` at the
top right, `input[name=commit]` button) and, last, `@import '/devise/custom/sessions'`, which takes the
first `devise/custom/sessions.scss` on the asset path: thecore_ui_rails_admin's in MyApp ACME, this
gem's empty file in the Dummy app (3,359 bytes compiled there).

**UIC-022 Logos and footer are overridable partials.** Given no override, then `_logos` renders
`img#main-menu-app-logo.main-menu-app-logo` with `app_logo.svg` and an empty `h1#main-menu-app-header`
and `h2#main-menu-app-description`, and `_footer` renders `Made by` + a link to
`https://github.com/gabrieletassoni/` with `logo.svg` + `using Thecore's Model Driven API` (link to
the model_driven_api repository). A host or ATOM with `app/views/layouts/_logos.html.erb` or
`_footer.html.erb` replaces them (thecore-example-overrides does).

**UIC-023 The sign-in script.** Given `devise/sessions.js`, then its whole content is
`console.log("I'm in login form");`.

## Common ApplicationController

What every controller inheriting the host's `ApplicationController` gets.
`ConcernCommonApplicationController` (`config/initializers/concern_common_application_controller.rb`),
included by `config/initializers/after_initialize.rb` (once, in `config.after_initialize`): CSRF
`protect_from_forgery with: :null_session, prepend: true` (GitHub #7, `config/brakeman.ignore`),
`rescue_from CanCan::AccessDenied`, and `store_user_location!` / `storable_location?`. The engine's own
`app/controllers/application_controller.rb` (the fallback when a host has none) adds `setup_white_label`.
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
| UIC-024 | host contract | proposed | |
| UIC-025 | security | proposed | existing, not id-named: `test/integration/forgery_null_session_test.rb` |
| UIC-026 | security | proposed | |
| UIC-027 | security | proposed | |
| UIC-028 | security | proposed | |
| UIC-029 | security | proposed | |
| UIC-030 | host contract | proposed | |
| UIC-031 | other | proposed | |

**Open questions**

1. UIC-026, a denial answers `302` to the sign-in page for every format: an XHR or JSON request gets
   a redirect to an HTML page instead of a status. Options: (a) keep; **(b) ★ recommended**: HTML
   keeps the redirect with the alert, a non-navigational request (XHR, JSON) gets `403` with
   `{"error": <message>}`; (c) always `403`.
2. UIC-027, a signed-in user denied an action loops: the denied page was stored as the return
   location before the action raised, the redirect to `/` sends them (with
   `You are already signed in.`, the denial message lost) back to the stored page, which denies
   again. No release/3 host has such a controller today. Options: (a) keep; **(b) ★ recommended**: on
   `AccessDenied` forget the stored location of the denied page and, for a signed-in user, redirect
   back (Referer) or to `after_sign_in_path_for` keeping the alert, like UIRA-036; (c) answer a
   signed-in user `403` and redirect only anonymous ones.
3. UIC-029, `storable_location?` and `store_user_location!` are public, so they are action methods
   of every inheriting controller (`InfoController.action_methods`; in MyApp ACME also
   thecore_ui_rails_admin's `after_sign_in_path_for`), reachable by any wildcard route. Options:
   **(a) ★ recommended**: make them private (and ask thecore_ui_rails_admin to do the same for
   `after_sign_in_path_for`); (b) keep.
4. UIC-030, the white-label view path never applies in a release/3 host: every host has its own
   `app/controllers/application_controller.rb`, which shadows the engine's, and no host has a
   `vendor/custombuilds/*/deltas` folder (only `.keep` files). Options: (a) keep as is (dead);
   (b) move `setup_white_label` into the concern so it runs in every host; **(c) ★ recommended**:
   drop `setup_white_label`, keep the engine's `ApplicationController` as an empty fallback (the
   brakeman.ignore entry stays valid); (d) drop the engine's `ApplicationController` too (a host
   without one then fails at boot, as with thecore_backend_commons' BC-001).
5. UIC-031, the concern is included once in `after_initialize`; in development a code reload
   rebuilds `ApplicationController` without it (no `:null_session`, no rescue, no stored location)
   until the server restarts. Options: **(a) ★ recommended**: include it in `config.to_prepare`
   (runs after each reload; thecore_ui_rails_admin's `after_initialize` has the same issue, note it
   there); (b) keep.

**UIC-024 The concern is included in the host's ApplicationController.** Given a host with its own
`ApplicationController < ActionController::Base` (the Dummy app's, MyApp ACME'), when the app finishes
initializing, then `ApplicationController.include?(ConcernCommonApplicationController)` is true, and so
for Devise's controllers (`Devise::SessionsController` included). A host without its own gets the
engine's `app/controllers/application_controller.rb` (read only).

**UIC-025 CSRF: a tokenless request runs on a throwaway session.** Given forgery protection on and a
user `worker@example.com`, when `POST /users/sign_in` with valid credentials and no or a wrong
`authenticity_token`, then Devise runs (`302`) but no `Set-Cookie` is sent, no `remember_user_token`
is set, and the next `GET /users/sign_in` renders the form (`200`: nobody signed in); a
`DELETE /users/sign_out` without token leaves the session signed in; with the form's token the user is
signed in. The strategy is `NullSession` in the Dummy app and in MyApp ACME.

**UIC-026 A denied action redirects to the sign-in page.** Given an anonymous request to an action
that raises `CanCan::AccessDenied, "Nope"`, then `302` to `main_app.root_url`
(`http://www.example.com/`) with flash `alert` `Nope`, shown on the sign-in page in an `alert-danger`
div; with no message, `You are not authorized to access this page.`; XHR, `.json` and
`Accept: application/json` requests get the same `302`.

**UIC-027 A denied signed-in user loops.** Given a signed-in user, when `GET /denied` raises
`AccessDenied`, then `302` to `/` with `Nope`; following it, `302` to `http://www.example.com/denied`
(the stored location) with the alert replaced by `You are already signed in.`, and so on.

**UIC-028 The page asked for is remembered for after sign-in.** Given a `GET` HTML request to a
non-Devise controller (`/info/swagger/v2?a=1`), then `session["user_return_to"]` becomes
`/info/swagger/v2?a=1`; an XHR `GET`, a non-`GET`, a request a Devise controller handles
(`/users/sign_in`) or a JSON request (`.json` or `Accept: application/json`, which `InfoController`
answers `406`) stores nothing. Devise keeps only the path and query: a location `//evil.example/x?y=1`
is stored as `/x?y=1`, `https://evil.example/x` as `/x` (no open redirect).

**UIC-029 The concern's helpers are public methods.** Given `InfoController`, then its
`action_methods` are `["storable_location?", "store_user_location!", "swagger"]` (in MyApp ACME also
`after_sign_in_path_for`); only `swagger` is routed.

**UIC-030 White-label views (engine fallback only).** Given a host with no `ApplicationController` of
its own and both `COMPOSE_PROJECT_NAME` and `BASE_DOMAIN` set, then each request prepends the view path
`vendor/custombuilds/<COMPOSE_PROJECT_NAME>.<BASE_DOMAIN>/deltas/app/views` (relative to the process
directory) (read only). Given a host with its own `ApplicationController` (all ten clones and MyApp
ACME), then `ApplicationController.method_defined?(:setup_white_label)` is false: nothing is prepended.

**UIC-031 The include survives no reload.** Given development with reloading, when
`ApplicationController` is reloaded, then it no longer includes the concern (included only in
`after_initialize`) (read only).

## OmniAuth request-phase CSRF

`require "omniauth/rails_csrf_protection"` (`lib/thecore_ui_commons.rb:14`) and the gemspec dependency
`omniauth-rails_csrf_protection >= 1.0, < 3` (2.0.1 in every host): OmniAuth's request phase
(`POST /users/auth/:provider`) checks the Rails CSRF token and refuses `GET`. The OAuth flow itself is
thecore_auth_commons' (AUTH OAuth seam).

Callers outside this gem: thecore_auth_commons' OAuth sign-in in every host with Entra ID or Google
variables; its `test/omniauth_request_methods_test.rb` states that it relies on this gem for the check.

| id | risk | status | test |
| --- | --- | --- | --- |
| UIC-032 | security | proposed | |
| UIC-033 | security | proposed | existing, not id-named: `test/integration/omniauth_csrf_test.rb` |
| UIC-034 | host contract | proposed | existing, not id-named: `test/integration/omniauth_csrf_test.rb` |

**Open questions**

1. The gemspec still allows `omniauth-rails_csrf_protection` 1.x, which uses
   `ActiveSupport::Configurable` (deprecated on Rails 8.1, gone in 8.2), although the gem now
   supports Rails 8.1 only and every host resolves 2.0.1. Options: **(a) ★ recommended**: `~> 2.0`;
   (b) keep `>= 1.0, < 3`.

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

`ThecoreUiCommons.save_files(files)` (`lib/thecore_ui_commons.rb:38-46`) and the partial
`app/views/thecore_utils/_drag_drop_uploader.html.erb` (a drop zone posting `files[]` by AJAX), with
the settings `importer.import_from_folder` and `importer.extension` ([Seeds](#seeds)).

Callers outside this gem: none. thecore-example-items-importer has its own
`ThecoreSpotItemsImporter.save_files` (`lib/thecore_example_items_importer.rb:39`, called by
`lib/root_actions/import.rb:26`), its own drop zone (`app/views/rails_admin/main/importer.html.erb`) and
seeds the same two settings; no view anywhere renders `thecore_utils/drag_drop_uploader` (its only
mention is the usage comment inside the partial).

| id | risk | status | test |
| --- | --- | --- | --- |
| UIC-035 | data integrity | proposed | |
| UIC-036 | security | proposed | |
| UIC-037 | security | proposed | |
| UIC-038 | data integrity | proposed | |
| UIC-039 | other | proposed | |

**Open questions**

1. UIC-035..UIC-039, the whole seam is dead code duplicated by thecore-example-items-importer, and
   unsafe as written: the extension check is unanchored and case-sensitive (`evil.txt.rb` accepted,
   `A.TXT` refused), no size limit, a same-name upload in the same millisecond overwrites, a path in
   the name only fails by accident, and it returns every file given, saved or not. Options:
   **(a) ★ recommended**: drop `save_files` and the partial (entries deleted with the code, ids not
   reused; the importer settings go with [Seeds](#seeds) question 1); (b) keep and fix it (basename
   only, anchored case-insensitive extension list, a size limit, unique names, return the saved
   files) and make thecore-example-items-importer call it, released as a pair; (c) keep as is.

**UIC-035 Accepted files are written under uploads.** Given `importer.import_from_folder` = an
existing folder `<dir>` and `importer.extension` = `txt`, when `save_files([a.txt, b.csv])` (uploaded
files), then `<dir>/uploads/` is created and holds exactly
`uploaded-<YYYYmmddHHMMSSLLL>-a.txt` (e.g. `uploaded-20261213055320196-a.txt`) with the uploaded bytes;
`b.csv` is skipped silently; the return value is the given array (`["a.txt", "b.csv"]`). A relative
folder is taken from the app root, an absolute one as is.

**UIC-036 The extension check.** Given `importer.extension` = `txt`, then `A.TXT` is skipped
(case-sensitive). Given `txt, csv` (spaces removed), the pattern is `/\.txt|\.csv$/`: `ok.csv`,
`evil.txt.rb` and `x.csv\nfoo` are written, `y.tx` is skipped. Given a blank extension, only a name
ending in `.` (`noext.`) is written.

**UIC-037 Path segments in a name.** Given an uploaded file named `../../escape.txt` (as a direct
caller could pass), then `Errno::ENOENT` (`…/uploads/uploaded-<ts>-../../escape.txt`) and nothing is
written anywhere; the traversal fails only because `uploaded-<ts>-..` is not a folder. Rack's multipart
parser already reduces `../../evil.txt` and `C:\dir\evil.txt` to `evil.txt` for real uploads.

**UIC-038 Missing settings and limits.** Given no `importer` settings, when `save_files([q.txt])`,
then the folder `<app root>/uploads` is created and nothing is written (blank extension, UIC-036);
`save_files([])` → `[]`; `save_files(nil)` → `NoMethodError`. No size limit; two files with the same
name in the same millisecond end up as one (read only).

**UIC-039 The drag-and-drop partial.** Given locals `target`, `file_upload_desc`, `file_upload_sub`,
`url`, when rendered, then a panel with the escaped description and subtitle, `div#<target>` as drop
zone, a progress bar and a script that, on drop, POSTs every file as `files[]` with jQuery `$.ajax` to
`url` (written ERB-escaped into a JS string: `/up?a=1&amp;b=&#39;2&#39;`), shows a check or an error
icon (Font Awesome 4 classes), and re-enables the zone. It needs jQuery and Font Awesome from the page
and sends no CSRF header itself (read only for the script).

## ECharts helpers

`Echarts::Speedometer`, `Vector`, `MultipleVectors`, `Binary`, `BinarySeries`, `Map` (`lib/echarts/*.rb`,
required by `lib/thecore_ui_commons.rb:8-13`): each `get_config(...)` returns a Hash of Apache ECharts
options (Ruby symbols, camelCase keys) that the caller sends to the browser as JSON;
`Speedometer.compute_percentage`, `compute_angle`, `compute_angles`, `compute_color` are its public
building blocks. ECharts itself is rails_charts' asset (UIC-049).

Callers outside this gem: only mysensor (3.3.0, host mysensor-default): `mysensor.chart_selector`
(`lib/mysensor.rb:61` Speedometer and `:62` Vector for scalar data, `:65` Binary and `:68` BinarySeries for
binary data, `:82` MultipleVectors for vectors; `Map` only in commented-out lines 57-58), called by its
`show_sample_chart` member action and its `user_dashboard` root action; mysensor passes floats (`to_f`)
for min, max and bounds and an Integer for binary values.

| id | risk | status | test |
| --- | --- | --- | --- |
| UIC-040 | host contract | proposed | |
| UIC-041 | host contract | proposed | |
| UIC-042 | other | proposed | |
| UIC-043 | host contract | proposed | |
| UIC-044 | host contract | proposed | |
| UIC-045 | host contract | proposed | |
| UIC-046 | host contract | proposed | |
| UIC-047 | other | proposed | |

**Open questions**

1. Ownership: only mysensor calls these helpers (ADR 0014 kind A in spirit: code serving one
   downstream gem). Options: **(a) ★ recommended**: move `lib/echarts` to mysensor with its entries,
   released as a pair (mysensor first, then this gem drops them); questions 2-5 then travel with the
   code; (b) keep them here as the shared chart helpers; (c) keep here but drop `Map` (no caller).
2. UIC-042, `Speedometer` divides by `lower_bound` for `splitNumber`: a lower bound of `0` raises
   `ZeroDivisionError` with Integers and gives `Infinity` with floats (sent as JSON `null`, so
   ECharts falls back to its default); Integer arguments also make every percentage an integer
   division (`0`). Options: **(a) ★ recommended**: compute in floats and derive `splitNumber` from
   the range only (e.g. `10`), never dividing by a bound; (b) keep.
3. UIC-044, `MultipleVectors` raises `NoMethodError` on empty stacks or non-numeric x values.
   Options: **(a) ★ recommended**: return `{title: {text: "No data"}}` (mysensor already uses such a
   fallback); (b) keep raising.
4. UIC-045, `Binary` is green only for a numeric `0`; the String `"0"` is red. Options: (a) keep
   (mysensor passes Integers); **(b) ★ recommended**: compare `value.to_i == 0`, as `BinarySeries` does.
5. UIC-047, `Map` centres on a fixed point (`[120.13066322374, 30.240018034923]`, Hangzhou) with the
   Baidu map extension and ignores its `title` argument. Options: **(a) ★ recommended**: drop `Map`
   (no caller); (b) centre on the first point and use the title.

**UIC-040 The gauge.** Given `Speedometer.get_config(50.0, 30.0, 70.0, -10.0, 120.0, "T", "S", "V")`,
then `title` `{text: "T", subtext: "S"}`, a `saveAsImage` toolbox, and two `gauge` series: the first
with `min -10.0`, `max 120.0`, `splitNumber 13.0` (`|(upper − lower) / lower|`), axis colours
`[[0.3076923076923077, "tomato"], [0.6153846153846154, "limegreen"], [1, "tomato"]]` and
`data [{value: 50.0, name: "V"}]`; the second (threshold marks, `z 3`) from `startAngle
141.9230769230769` to `endAngle 58.84615384615384`, `min 30.0`, `max 70.0`, `splitNumber 1`.

**UIC-041 Gauge colours and angles.** Given `compute_color(min, max, min%, max%)`, then
`(0, 0)` → `[[1, "dodgerblue"]]`; `(2, 8, 0.2, 0.8)` → `[[0.2, "tomato"], [0.8, "limegreen"], [1, "tomato"]]`;
`(8, 2)` → `[[1, "limegreen"]]`; `(5, 5)` → `[[1, "dodgerblue"]]`; `(0, 8, 0, 0.8)` →
`[[0.8, "limegreen"], [1, "tomato"]]`; `(2, 0, 0.2, 0)` → `[[0.2, "tomato"], [1, "limegreen"]]`; the
colours are overridable (`color_ok`, `color_error`, `color_generic`). `compute_angle(p)` is
`225 − p × 270` (`compute_angles(0.5, 0.0, 1.0)` → `[225.0, -45.0, 90.0]`).

**UIC-042 Gauge edge cases.** Given a lower bound `0` with Integers
(`get_config(5, 2, 8, 0, 10, …)`), then `ZeroDivisionError`; with floats, `splitNumber` is `Infinity`
(JSON `null`); given Integers `(5, 3, 8, 1, 11)`, then percentages are `0`: colours
`[[0, "tomato"], [0, "limegreen"], [1, "tomato"]]`, threshold `startAngle 225`, `splitNumber 10`.
Equal bounds `(10.0, 10.0)` give `splitNumber 0.0` and non-finite percentages.

**UIC-043 The time series line.** Given `Vector.get_config(["a", "b"], [1, 2], 0, 3, -1, 4, "T", "S",
"X", "Y")`, then keys `grid, title, toolbox, tooltip, xAxis, yAxis, series`: toolbox `saveAsImage,
dataView, dataZoom, restore`, tooltip `trigger "axis"`, `xAxis {type "category", data ["a", "b"], name
"X"}`, `yAxis {type "value", name "Y", min -1, max 4}`, one smooth `line` series `Values` coloured
`dodgerblue` with mark lines `Min Reference` at `0` (`limegreen`) and `Max Reference` at `3`
(`tomato`).

**UIC-044 Several series on one value axis.** Given stacks `[[[1, 5], [2.5, 6]], [[0.5, 1]]]` and
legend `["L1", "L2"]`, then `xAxis {type "value", data [0.5, 1, 2.5], min 0, max 3}` (sorted unique x,
floor of the first, ceil of the last), one smooth `line` series per stack named after the legend with
the stack as data and the same Min/Max mark lines, a scrolling legend at the bottom; a legend shorter
than the stacks names the rest `nil`. Empty stacks or String x values → `NoMethodError`.

**UIC-045 The current binary value.** Given `Binary.get_config(value, "T", "S", "Y")`, then one `pie`
series `Alert` (radius `50%`) with one datum `{value: value, name: "Y"}` coloured `limegreen` when
`value == 0` and `tomato` otherwise (`1`, `"0"`, `nil` → `tomato`); tooltip `trigger "axis"`.

**UIC-046 The binary time series.** Given `BinarySeries.get_config(["a", "b", "c", "d"], ["1", 0, nil,
"1.0"], …)`, then one `bar` series `Values` with one datum `{value: 1}` per x, coloured `tomato` where
`values[i].to_i == 1` and `limegreen` otherwise (a missing value is `limegreen`), on a category x axis;
the inputs are logged at debug level.

**UIC-047 The path map.** Given points `[[1, 2, "t1"], [3, 4, "t2"], [5, 6, "t3"]]`, then one `lines`
series on `bmap` with two polyline segments `[[1, 2], [3, 4]]` (label `t2`) and `[[3, 4], [5, 6]]`
(label `t3`), purple, opacity 0.6; `bmap` centred on `[120.13066322374, 30.240018034923]`, zoom 14,
roam, a fixed grey style; fewer than two points → no segment; the title is not used.

## Assets and shared views

The rest of the front end shipped here. The precompile list (`config/initializers/assets.rb`) and
Sprockets' `export_concurrent = false` (`config/initializers/application_config.rb:5-7`);
`app/assets/javascripts/thecore_ui_commons.js` (requires rails_charts' `echarts.min.js` and
`echarts/theme/dark.js`), `app/assets/stylesheets/thecore_ui_commons.scss` (empty, "override in your
engine"), `thecore_ui_commons/variables.scss`, `thecore_ui_commons/alerts.scss`, the images `logo.svg`
and `app_logo.svg`, and the unlinked `app/assets/javascripts/manifest.json`, `browserconfig.xml`,
`app/active_job_monitor.js`; the views `app/views/kaminari/*` (seven pagination partials),
`layouts/mailer.html.erb` / `mailer.text.erb`, `contact_mailer/contact_message.html.erb`, and
`ThecoreHelper#line_break`.

Callers outside this gem: thecore_ui_rails_admin's `app/assets/javascripts/rails_admin/custom/ui.js.erb:1`
(`//= require 'thecore_ui_commons'`: ECharts on every RailsAdmin page, which mysensor's chart scripts and
thecore_tracker_models' rails_charts helpers rely on), its `rails_admin/custom/theming.scss:17,20`
(imports `thecore_ui_commons` and `thecore_ui_commons/alerts`), `variables.scss:19`, `dashboard.scss:1`
and `devise/custom/sessions.scss:1` (import the variables); thecore-example-overrides'
`rails_admin/custom/thecore/theming.scss:2` (imports the variables); the hosts' own `app_logo.svg`
(UIRA-046). No caller renders the Kaminari partials with the default theme (RailsAdmin passes
`theme: 'ra-twitter-bootstrap'`, model_driven_api answers JSON), every host and the Dummy app have
their own `layouts/mailer.*` (which shadow these), and no `ContactMailer` exists anywhere.

| id | risk | status | test |
| --- | --- | --- | --- |
| UIC-048 | host contract | proposed | |
| UIC-049 | host contract | proposed | |
| UIC-050 | host contract | proposed | |
| UIC-051 | other | proposed | |
| UIC-052 | host contract | proposed | |
| UIC-053 | other | proposed | |
| UIC-054 | other | proposed | |
| UIC-055 | security | proposed | |
| UIC-056 | other | proposed | |
| UIC-057 | other | proposed | |

**Open questions**

1. UIC-053..UIC-057, dead views and assets: the Kaminari partials (no consumer uses the default
   theme), the mailer layouts (shadowed in every host), `contact_mailer/contact_message` with
   `line_break` (no mailer, and its translation keys do not exist), `manifest.json`,
   `browserconfig.xml` (points to a missing `mstile-150x150.png`) and `app/active_job_monitor.js`
   (a console log; thecore_ui_rails_admin has its own monitor script). Options:
   **(a) ★ recommended**: drop them all (entries deleted with the code, ids not reused);
   (b) keep them; (c) drop only the shadowed and unlinked ones, keep the Kaminari partials as an
   app-wide default.
2. UIC-049, `thecore_ui_commons.js` puts the whole ECharts library (1.1 MB) on every RailsAdmin page
   through thecore_ui_rails_admin. Options: **(a) ★ recommended**: keep (mysensor's and the tracker
   charts need the global `echarts`); (b) move the require to the ATOMs that draw charts (mysensor,
   thecore_tracker_models, myshop_charts), released together.
3. UIC-052, `logo.svg` and `app_logo.svg` are the same 533,498-byte SVG. Options: **(a) ★
   recommended**: keep both names (hosts override `app_logo.svg` only) and leave the file as is;
   (b) replace them with a smaller optimised SVG.

**UIC-048 The precompile list.** Given the host's Sprockets, then `app_logo.svg`, `logo.svg`,
`devise/sessions.css`, `devise/sessions.js`, `thecore_ui_commons.js`, `thecore_ui_commons.css` and
`thecore_ui_commons/variables.css` are added to `config.assets.precompile`, and the environment's
`export_concurrent` is `false`.

**UIC-049 The shared manifests.** Given the asset pipeline, then `thecore_ui_commons.js` is rails_charts'
`echarts.min.js` followed by `echarts/theme/dark.js` (1,123,921 bytes, starting with the Apache licence
header), and `thecore_ui_commons.css` is empty; a host or ATOM file with the same name earlier on the
asset path replaces either.

**UIC-050 The colour variables.** Given an SCSS file importing `thecore_ui_commons/variables`, then
it gets, each `!default` (so a value set before the import wins): `$primary #2e5670`, `$body-bg #fff`,
`$background #f1f1f1`, `$shadows #1c3444`, `$text-highlight #fad23c`, `$neutral #999999`,
`$success #37BC9B`, `$info #ebebeb`, `$warning #F6BB42`, `$danger #E9573F`, and the derived
`$element*`, `$gray-*`, `$brand-*`, `$text*`, `$link*` (`$link-hover-decoration underline`); compiled
alone it is empty CSS.

**UIC-051 Alert placement.** Given `thecore_ui_commons/alerts`, then `.alert` sits at the bottom
right (`bottom 3.3em`, `right 2.5em`, `z-index 9999`, `border-radius 2em`, all `!important`) and fades
from opacity 1 to 0 over 5 s after a 2 s delay, staying in the page.

**UIC-052 Default logos.** Given no host override, then `logo.svg` and `app_logo.svg` are the same
Thecore SVG (533,498 bytes); a host's own `app_logo.svg` replaces the latter on the sign-in page
(UIC-022) and in RailsAdmin (UIRA-046).

**UIC-053 Kaminari default theme.** Given a view calling `paginate` without `theme:`, then this gem's
partials render `ul.pagination` with `li` items (`li.active` for the current page, `li.disabled` for a
gap, first/prev/next/last links from `views.pagination.*`, `remote:` passed through) (read only: the
Dummy app has no paginated page).

**UIC-054 Mailer layouts.** Given a mailer with no `layouts/mailer` of the host, then the HTML layout
is an XHTML 1.0 Transitional document with `<body style="margin: 0;">` around the content, the text one
the content alone (read only: the Dummy app's own layouts win, as every host's do).

**UIC-055 The contact message view.** Given `@name` `N`, `@email` `e@x` and `@message`
`"hi\n<script>x</script><b>b</b>"`, when `contact_mailer/contact_message` renders, then the message is
`hi<br>xb` (newlines become `<br>`, every other tag is stripped), preceded by the lines
`contact_mailer.message.domain` (with `ENV["DOMAIN"]`) and `contact_mailer.message.from`, which are
missing in both locales and render as `translation_missing` spans `Domain` and `From`.

**UIC-056 Line breaks to br.** Given `line_break("a\n<b>x</b>")`, then `"a<br/><b>x</b>"`, not marked
HTML-safe (so `<%= %>` escapes it); `line_break(nil)` → `NoMethodError`.

**UIC-057 Unlinked assets.** Given the Dummy app in test, then `manifest.json` (short name `Thecore`,
both logos, theme `#37505C`, standalone, portrait), `browserconfig.xml` (tile `mstile-150x150.png`,
`#da532c`) and `app/active_job_monitor.js` (`console.log("APP/active_job_monitor.js")`) resolve, but
they are not in the precompile list and no page links them (in production they are not served).

## Translations

`config/locales/{en,it}.yml`, `{en,it}.ra_settings.yml`, `{en,it}.simple_form.yml`, loaded into every
host (engine locales load after the framework's, before the host's own).

Callers outside this gem: `admin.settings.label` (thecore_ui_rails_admin's `concern_settings.rb:13`,
`concern_target.rb:10`, `concern_role.rb:10`, `concern_ldap_server.rb:17`, `concern_action.rb:10`,
`concern_permission.rb:10`, `concern_predicate.rb:10`, `concern_role_user.rb:10`,
`concern_permission_role.rb:10`, `concern_user.rb:34`; myapp's `rails_admin/office.rb:6`,
`rails_admin/team.rb:6`), `admin.settings.registries` (thecore-example-items-common
`rails_admin/item.rb:6`), `admin.settings.advanced` (thecore-example-items-importer
`rails_admin/import_file.rb:6`); RailsAdmin's label of `ThecoreSettings::Setting`; the importer keys
(`file_upload`, `file_upload_subtitle`, `please_drag_and_drop_here`, `run_import`, `loading`,
`import_success`) are also defined by thecore-example-items-importer, whose values win in MyApp ACME
(`Upload File`, `Esecuzione del comando`). `tiered_times` lost its only user when
thecore_backend_commons 3.19.0 removed `Integer#to_tiered_times` (BC-075). No caller found for
`admin.actions.charts`, `admin.links`, `admin.settings.operations`, `admin.tools`, `advanced`,
`contact`, `current_user`, `dashboard`, `devise.omniauth.labels`, `devise.sessions.new.*`, `hello`,
`main_records`, `manage`, `master_data`, `settings`, `sign_out`, `dont_leve_or_drag_here` (only the
dead partial, UIC-039), or `simple_form.*` (no host bundles simple_form).

| id | risk | status | test |
| --- | --- | --- | --- |
| UIC-058 | host contract | proposed | |
| UIC-059 | host contract | proposed | |
| UIC-060 | host contract | proposed | |
| UIC-061 | other | proposed | |
| UIC-062 | other | proposed | |

**Open questions**

1. UIC-059, `errors.messages.invalid` replaces Rails' generic "is invalid" for every model in every
   host: `Email Invalid characters`, Italian `contiene caratteri non validi`, also where the cause is
   not a character (a bad format, an inclusion list, a wrong association). Options: (a) keep;
   **(b) ★ recommended**: drop the override, so Rails' (and rails-i18n's) wording applies;
   (c) keep it only as a custom message on the validations that check characters, in their ATOMs.
2. UIC-061, `it.simple_form.yml` writes `yes:` / `no:` unquoted, which YAML reads as the booleans
   `true` / `false`, so the Italian `simple_form.yes` / `no` do not exist; and no host bundles
   simple_form. Options: **(a) ★ recommended**: drop both `simple_form` locale files; (b) quote the
   keys.
3. UIC-062, keys with no caller (the list in the seam paragraph, plus `tiered_times` since
   thecore_backend_commons 3.19.0); among them the typo `Analisys` and OmniAuth labels using two
   different Font Awesome syntaxes (`fa-brands fa-microsoft` in English, `fa fa-microsoft` in
   Italian). Options: **(a) ★ recommended**: drop every key with no caller, keep `admin.settings.*`,
   the Setting model name and the importer keys until thecore-example-items-importer is checked to
   define all of them (it does today); (b) keep all, fix the typo and the icon classes.

**UIC-058 RailsAdmin navigation labels.** Given the locale `en`, then `admin.settings.label`
`Settings`, `admin.settings.advanced` `Advanced`, `admin.settings.registries` `Registries`,
`admin.settings.operations` `Operations`, `admin.links.label` `Links`, `admin.tools.label` `Tools`,
`admin.actions.charts` `menu: Analisys`, `title: Charts`, `breadcrumb: Charts`; in `it`
`Impostazioni`, `Avanzate`, `Anagrafiche`, `Operatività`, `Collegamenti`, `Strumenti`, `Analisi` /
`Grafici` / `Grafici`.

**UIC-059 The generic invalid message.** Given a `User` with email `bad`, when validated in `en`,
then the message is `Email Invalid characters`; `I18n.t("errors.messages.invalid")` is
`Invalid characters` in `en` and `contiene caratteri non validi` in `it` (same in MyApp ACME).

**UIC-060 The settings model's name.** Given `ThecoreSettings::Setting.model_name.human`, then
`Configurations` in `en` and `Configurazioni` in `it` (MyApp ACME too); also `settings`
`Settings`/`Impostazioni` and `master_data` `Registries`/`Anagrafiche`.

**UIC-061 simple_form keys.** Given `en`, `simple_form.yes` is `Yes`, `no` `No`,
`required.html` `*`, `error_notification.default_message` `Please review the problems below:`; given
`it`, `simple_form.yes` is missing (the keys are `[true, false, :required, :error_notification]`),
`error_notification.default_message` `Per piacere, controlli gli errori riportati:`.

**UIC-062 Other keys.** Given `en`, then `tiered_times.dd` gives `0 Days`, `1 Day`, `2 Days` for
counts 0, 1, 2 (and `hh` Hours, `mm` Minutes, `ss` Seconds; Italian `Giorni`/`Ore`/`Minuti`/`Secondi`),
`devise.omniauth.labels.entra_id.html` `Sign in with Microsoft <i class="fa-brands fa-microsoft"></i>`
(Italian `Sign in con Microsoft <i class="fa fa-microsoft"></i>`, and the same for `google_oauth2`),
and the flat keys of the seam paragraph with the values in `config/locales/{en,it}.yml`.

## Engine wiring and dependencies

What loading the gem does to the host. `lib/thecore_ui_commons.rb:1-16` (requires
thecore_backend_commons, haml, haml-rails, groupdate, rails_charts, the ECharts helpers,
omniauth/rails_csrf_protection, the engine); the gemspec; `config/initializers/helper_charts.rb`
(`Helpers::ChartsHelper`, empty but for commented examples, included into `ActionView` with
`ActiveSupport.on_load(:action_view)`); `config/initializers/abilities.rb` (`Abilities::ThecoreUiCommons`);
`config/initializers/add_to_db_migrations.rb`; `config/initializers/application_config.rb:1`
(`filter_parameters += [:password]`); the `puts` at the top of
`config/initializers/concern_common_application_controller.rb`. Internal: `engine.rb`, `version.rb`, the
empty rake file.

Callers outside this gem: `Helpers::ChartsHelper` is reopened by myshop_models 3.9.0
(`config/initializers/charts_helper.rb`, the `charts_high_*` / `charts_medium_*` methods that
myshop_charts 3.2.0's `rails_admin/main/analytics.html.erb` draws) and thecore_tracker_models 3.1.6
(`config/initializers/charts_helper.rb`, using rails_charts' `area_chart` / `pie_chart`, which it does
not declare: it gets rails_charts from this gem); thecore_auth_commons' ability concern merges
`Abilities::ThecoreUiCommons` (`config/initializers/concern_cancancan.rb:13`); groupdate is used only by
myshop_charts, which declares it itself; no `.haml` template exists in this gem, the hosts or any gem of
their bundles other than third-party ones.

| id | risk | status | test |
| --- | --- | --- | --- |
| UIC-063 | host contract | proposed | |
| UIC-064 | security | proposed | |
| UIC-065 | security | proposed | |
| UIC-066 | other | proposed | |
| UIC-067 | other | proposed | |
| UIC-068 | host contract | proposed | existing, not id-named: `test/gemspec_test.rb` |

**Open questions**

1. UIC-068, `haml` and `haml-rails` are runtime dependencies (and required) but nothing renders HAML.
   Options: **(a) ★ recommended**: drop both from the gemspec and `lib/thecore_ui_commons.rb`;
   (b) keep.
2. UIC-068, `groupdate` is a dependency this gem never calls (myshop_charts declares its own).
   Options: **(a) ★ recommended**: drop it; (b) keep.
3. UIC-068, `rails_charts` has no version bound, though `thecore_ui_commons.js` requires its asset
   paths and thecore_tracker_models uses its helpers through this gem. Options:
   **(a) ★ recommended**: `~> 1.0`, and tell thecore_tracker_models to declare rails_charts itself;
   (b) `~> 1.0` only; (c) keep unbounded.
4. UIC-064, `Abilities::ThecoreUiCommons` grants nothing. Options: **(a) ★ recommended**: drop it,
   as thecore_backend_commons dropped its own (BC-076); no test or ATOM loads it by name; (b) keep it
   as a placeholder.
5. UIC-066, `db/migrate` of this gem is added to the host's migration paths, but the folder does
   not exist. Options: **(a) ★ recommended**: drop `add_to_db_migrations.rb`; (b) keep for future
   migrations.
6. UIC-067, the gem prints `CommonApplicationController Concern from ThecoreUiCommons` to standard
   output at every boot (console, runner, rake, test runs). Options: **(a) ★ recommended**: drop the
   `puts`; (b) log it at debug level.
7. UIC-063, `Helpers::ChartsHelper` keeps about 40 lines of commented-out demo charts. Options:
   **(a) ★ recommended**: keep the empty extension point, drop the commented examples, and record the
   extension point in GLOSSARY.md; (b) keep as is.
8. UIC-068, gemspec details: `changelog_uri` points to `blob/master/CHANGELOG.md` (the branch is
   `release/3`), and there is no `required_ruby_version`. Options: **(a) ★ recommended**: point `changelog_uri`
   at `release/3` and add `required_ruby_version >= 3.3` (the line's Ruby); (b) change nothing.

**UIC-063 The charts helper extension point.** Given the app booted, then
`ActionView::Base.include?(Helpers::ChartsHelper)` is true and the module defines no method here; a
method an ATOM adds to `Helpers::ChartsHelper` is callable from every view, together with rails_charts'
helpers (`area_chart` is defined on `ActionView::Base`).

**UIC-064 No ability from this gem.** Given any user, then `Abilities::ThecoreUiCommons.new(user)`
has 0 rules; it is one of the `Abilities` constants (`[:ThecoreAuthCommons, :ThecoreUiCommons]` in the
Dummy app) merged by thecore_auth_commons.

**UIC-065 Passwords are filtered from logs.** Given the app booted, then
`Rails.application.config.filter_parameters` includes `:password` (the Dummy app's list is
`[:password, :passw, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :ssn]`).

**UIC-066 A migration path that does not exist.** Given the app booted, then
`Rails.application.paths["db/migrate"]` includes `<gem>/db/migrate`, which is not a folder.

**UIC-067 Boot output.** Given any boot (tests, runner, console), then standard output gets
`CommonApplicationController Concern from ThecoreUiCommons`.

**UIC-068 The dependency closure.** Given the gemspec, then the runtime dependencies are
`rails >= 8.1, < 8.2`, `thecore_backend_commons ~> 3.0`, `thecore_auth_commons ~> 3.7, >= 3.7.1`,
`omniauth-rails_csrf_protection >= 1.0, < 3`, `haml ~> 6.0`, `haml-rails ~> 2.1`, `groupdate ~> 6.0`
and `rails_charts` (any version); the licence is `MIT` with `LICENSE` among the files.

## Seeds

`db/seeds.rb`: prints `Loading ThecoreUiCommons seeds` and seeds `importer.import_from_folder` and
`importer.extension` through `Thecore::Seed.save_setting` (thecore_auth_commons: writes when the row
is missing or blank, keeps any other value, AUTH-012..018).

Callers outside this gem: the hosts' `thecore:db:seed` / `thecore:db:update` (engine seeds in order);
the settings are read by `ThecoreUiCommons.save_files` (dead, [File upload](#file-upload-to-the-importer-folder))
and by thecore-example-items-importer, whose `db/seeds.rb:3` seeds `importer.import_from_folder`
`tmp/imports` too.

| id | risk | status | test |
| --- | --- | --- | --- |
| UIC-069 | data integrity | proposed | |

**Open questions**

1. UIC-069, the two importer settings belong to thecore-example-items-importer, which seeds them itself;
   here they only serve the dead `save_files`. Options: **(a) ★ recommended**: drop this gem's seeds
   together with `save_files` (File upload question 1 (a)); existing rows stay in the hosts;
   (b) keep.

**UIC-069 The importer settings are seeded once.** Given no `importer` rows, when the seeds run, then
`extension` = `txt` and `import_from_folder` = `tmp/imports`, with output `Loading ThecoreUiCommons
seeds`, `Seed setting importer: import_from_folder written`, `Seed setting importer: extension
written`; run again after an admin set `extension` to `csv`, both are `kept` and `csv` stays; a blank
`extension` is written back to `txt`.

## Optional integrations

Every guard on a constant outside the gemspec's dependency closure, classified at the ATOM test
standard adoption (thecore_ui_commons#9, 2026-12-06) per thecore ADR 0014, extended by the full draft
of 2026-12-13.

| guard | seam | kind | action |
| --- | --- | --- | --- |
| `config/initializers/assets.rb` `Rails.application.config.assets` (unguarded: Sprockets, not a dependency) and the sign-in layout's SCSS (`app/assets/stylesheets/devise`) | Assets and shared views, Sign-in routes and layout | C | host contract: the host's asset pipeline (Sprockets + sassc-rails, which the hosts run for RailsAdmin); the Dummy app gets them from the Gemfile's dev/test gems `sprockets-rails` and `sassc-rails` and `test/dummy/app/assets/config/manifest.js` |
| `config/initializers/application_config.rb:5` `Rails.application.config.assets.configure` (unguarded) | Assets and shared views | C | the same host contract as the row above (UIC-048); thecore_backend_commons guards its own with `respond_to?(:assets)` (BC-070), this gem needs no guard because its sign-in layout needs Sprockets anyway |
| `config/initializers/after_initialize.rb` `ApplicationController` (unguarded) | Common ApplicationController | C | host contract: the host's `ApplicationController` (this engine's `app/controllers/application_controller.rb` when the host has none), into which `ConcernCommonApplicationController` is included (UIC-024); the Dummy app's `test/dummy/app/controllers/application_controller.rb` |
| `app/controllers/application_controller.rb:6` `ENV["COMPOSE_PROJECT_NAME"]` / `ENV["BASE_DOMAIN"]` and the folder `vendor/custombuilds/<…>/deltas/app/views` | Common ApplicationController | C | host contract on paper, dead in every release/3 host (shadowed by the host's own controller, no deltas folder); Common ApplicationController question 4 |
| `app/views/layouts/devise/sessions.html.erb:27` `Rails.root.join("version").existence` | Sign-in routes and layout | C | host contract: the host's `version` file; present and absent cases are UIC-015 |
| `app/assets/stylesheets/devise/sessions.scss:205` `@import '/devise/custom/sessions'` (an empty default here) | Sign-in routes and layout | B | extension point with a default: thecore_ui_rails_admin's `devise/custom/sessions.scss` wins on the asset path (UIC-021, probed in MyApp ACME); each side tests its half |
| `config/initializers/helper_charts.rb:48` `Helpers::ChartsHelper` (empty module included in ActionView) | Engine wiring and dependencies | B | extension point with an empty default, reopened by myshop_models and thecore_tracker_models (UIC-063); this gem tests the inclusion, each ATOM its charts |
| `app/views/thecore_utils/_drag_drop_uploader.html.erb:73-143` jQuery `$` and Font Awesome classes (unguarded, the page's scripts) | File upload to the importer folder | not classified | follows File upload question 1: dropped with the partial (★), or a host contract (C) if kept |
| `config/routes.rb` `ThecoreAuthCommons.respond_to?(:oauth_vars?)`, until 3.5 | Sign-in routes and layout | D | dead branch: `oauth_vars?` exists since thecore_auth_commons 3.5.2 and the gemspec requires `>= 3.7.1`; the probe was deleted at the adoption, `ThecoreAuthCommons.oauth_vars?` alone decides the OmniAuth callbacks controller |

Not integrations: the Swagger version discovery reads the host's routes (`api/vN/info/swagger`, drawn
by model_driven_api when the host loads it, ADR 0003) and names no constant of it: with no such
route the list is empty. Swagger UI is fetched by the browser from cdnjs (a network dependency, no
Ruby constant; Swagger question 6). `Settings.app_name rescue "Thecore"` in `layouts/_head.html.erb` and
`Settings.ns(:importer)` in `ThecoreUiCommons.save_files` are thecore_settings, inside the
dependency closure (via thecore_backend_commons). `Thecore::Seed` (seeds), `Users::SessionsController`
and `Users::OmniauthCallbacksController` (routes), `CanCan::*`, Devise and Kaminari (required by
thecore_auth_commons) are in the closure too. The `rails_admin.send(...)` in
`thecore_utils/_drag_drop_uploader.html.erb` is inside a commented usage example, not code. The Dummy
app's Gemfile adds only `pg`, `minitest`, `minitest-reporters` and the asset host contract
(`sprockets-rails`, `sassc-rails`): no shipped Ruby code needs a gem missing from the gemspec. Declared
but unused by this gem's code: `haml`, `haml-rails`, `groupdate` (Engine wiring questions 1-2). The
ECharts helpers name no guard; their only consumer is mysensor (ECharts question 1, ADR 0014 kind A in
spirit).
