# Server-side route introspection for Swagger version discovery

Supersedes [ADR-0001](0001-client-side-swagger-version-discovery.md).

The API routes (`api/vN/info/swagger`) are provided by the `model_driven_api` gem, which means the host app's route set is the authoritative source of truth for which versions exist. We introspect `Rails.application.routes` for paths ending in `api/vN/info/swagger`, extract the version identifiers, and expose them as `ThecoreUiCommons.swagger_api_versions` (when and how often the scan runs: see the amendment below). The Version Nav Banner is then rendered server-side in ERB — no JavaScript probing, no discovery modal.

## Why this supersedes ADR-0001

ADR-0001 rejected server-side approaches because of HTTP round-trip latency. Route introspection is not HTTP probing — it is an in-process scan of an already-loaded data structure, costing microseconds. The original objection does not apply here. Route introspection is also more authoritative than HTTP probing: a route that exists in `Rails.application.routes` is guaranteed to be routable, whereas an HTTP HEAD request could fail for transient reasons unrelated to whether the version exists.

## Considered options

- **Client-side sequential HTTP probing** (ADR-0001) — rejected because it requires a discovery modal, adds JavaScript complexity, and the probing is unreliable (transient network errors, CORS, timeouts). Route introspection makes it unnecessary.
- **Explicit engine config** (`ThecoreUiCommons.swagger_versions = [...]`) — rejected because it requires host apps to manually stay in sync with their own mounted routes.

## Amendment (2026-12-13): a lazy, memoised scan instead of `after_initialize`

The first implementation scanned once in `config.after_initialize`. On Rails 8 the routes are drawn
lazily, so a scan at that moment could find none; `00865f1` (2026-06-09) replaced it with a scan on
every call, which this ADR still described as a startup scan. The behaviour inventory (UIC-004,
thecore_ui_commons#10) settles it: the scan runs on the first call and is memoised;
`ActiveSupport.on_load(:after_routes_loaded)` (registered by `ThecoreUiCommons::Engine`) forgets the
memo whenever the routes are loaded again, so the lazy first load and a code reload in development are
both seen. Only paths ending in `/api/vN/info/swagger` (optionally `(.:format)`) count, one entry per
version number (UIC-003).
