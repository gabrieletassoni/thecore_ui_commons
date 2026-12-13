# thecore_ui_commons

A Rails engine that provides shared UI artifacts — layouts, assets, view partials, and charting helpers — used across all Thecore-based host applications.

## Language

### Core concepts

**Engine**:
`ThecoreUiCommons::Engine`, a Rails engine mounted into host apps. Provides shared Sprockets assets, layouts, partials, helpers, and controllers with zero host-app boilerplate.
_Avoid_: plugin, gem module

**Shared Assets**:
Sprockets-managed CSS (`thecore_ui_commons.scss`) and JS (`thecore_ui_commons.js`) manifests that host apps include. Split into sub-partials under `app/assets/stylesheets/thecore_ui_commons/` (e.g. `alerts.scss`, `variables.scss`).
_Avoid_: asset bundle, stylesheet bundle

**ECharts Helper**:
A family of plain Ruby classes under `lib/echarts/` that generate Apache ECharts-compatible configuration hashes: `Vector`, `MultipleVectors`, `Binary`, `BinarySeries`, `Speedometer`, `Map`. Used by host apps to build chart config objects server-side before passing them to the frontend.
_Avoid_: chart builder, graph helper

### Layouts and partials

**Devise Session Layout** (`layouts/devise/sessions.html.erb`):
The Devise sign-in page layout (`/` and `/users/sign_in`). Includes the `_head`, `_logos` and `_footer` partials and loads `devise/sessions.js` + `devise/sessions.css` (which imports the `devise/custom/sessions.scss` extension point). Its title is `ThecoreHelper#thecore_app_name`: the `main.app_name` setting, else `APP_NAME`, else `Thecore`.

**Shared Flash Partial** (`shared/_flash.html.erb`):
Renders one Bootstrap-classed alert div per flash (no close button: the alerts fade out by CSS).

**Kaminari Views** (`views/kaminari/`):
Bootstrap-compatible pagination partials that override Kaminari's defaults app-wide.

**Drag-Drop Uploader** (`thecore_utils/_drag_drop_uploader.html.erb`):
A reusable partial for drag-and-drop file uploads.

**Mailer Layout** (`layouts/mailer.html.erb` / `mailer.text.erb`):
Base HTML and text layouts used by ActionMailer in host apps.

**Swagger UI Layout** (`layouts/swagger.html.erb`, `views/info/swagger.html.erb`):
Renders the vendored Swagger UI (`vendor/swagger-ui`, served at `/info/swagger-ui/<version>`) for API documentation via the `InfoController`.

### Controllers and helpers

**ApplicationController** (`app/controllers/application_controller.rb`):
Empty fallback for a host without its own; `ConcernCommonApplicationController` is included into the host's `ApplicationController` in `to_prepare`: CSRF `:null_session`, the stored location for after sign-in, and access denied (redirect with the message for pages, `403` JSON for XHR/JSON requests).

**InfoController** (`app/controllers/info_controller.rb`):
Serves the Swagger UI documentation page at the engine's info route.

**ThecoreHelper** (`app/helpers/thecore_helper.rb`):
View helper methods shared across all Thecore host apps.

### Swagger versioning

**Version Nav Banner**:
A fixed strip rendered above the `#swagger-ui` div listing all discovered API versions as links, with the current version highlighted. Injected into the page after Version Discovery completes.
_Avoid_: version switcher, version dropdown, version tabs

**Version Discovery**:
Server-side route introspection — scanning `Rails.application.routes` for paths ending in `/api/vN/info/swagger` — that determines which API versions the host app exposes. Scanned on first use and memoised in `ThecoreUiCommons.swagger_api_versions` until the routes are loaded again; used to render the Version Nav Banner server-side.
_Avoid_: version detection, version enumeration, version scan, client-side probing

### Assets

**Logo SVGs** (`app/assets/images/`):
`logo.svg` and `app_logo.svg` — default Thecore logo assets overridable by host apps.

**Active Job Monitor** (`app/assets/javascripts/app/active_job_monitor.js`):
JavaScript for polling and displaying background job status in the UI.

**Sign-in script** (`app/assets/javascripts/devise/sessions.js`):
An empty extension point the Devise Session Layout links; a host or ATOM earlier on the asset path replaces it.
