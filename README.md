# thecore_ui_commons

A Rails engine providing shared UI artifacts for [Thecore](https://github.com/gabrieletassoni/thecore/tree/release/3)-based host applications.

## What it provides

- **Layouts** — Devise session page, Swagger UI, mailer (HTML + text)
- **Partials** — Bootstrap flash alerts, Kaminari pagination, drag-drop file uploader, logos
- **ECharts helpers** — Ruby classes for building Apache ECharts config server-side (`Vector`, `MultipleVectors`, `Binary`, `BinarySeries`, `Speedometer`, `Map`)
- **Swagger versioning** — `/info/swagger/:version` with automatic version discovery from mounted routes
- **Assets** — shared CSS/JS manifests, Active Job monitor, Devise i18n injection

## Installation

Add to your host app's `Gemfile`:

```ruby
gem 'thecore_ui_commons', '~> 3.0'
```

The engine mounts automatically. No configuration required.

## Swagger UI

The Swagger UI is available at `/info/swagger` (redirects to the highest API version the host serves, `/info/swagger/v2` when none is found; a version the host does not serve answers 404).

If your app mounts `model_driven_api`, the engine discovers all available API versions by scanning `Rails.application.routes` for paths ending in `/api/vN/info/swagger` (once, on first use, again after the routes are reloaded). A version nav banner appears automatically above the Swagger UI — no configuration needed.

The page uses Swagger UI 5.36.0 (Apache-2.0), vendored in `vendor/swagger-ui` with its licence and notices and served by the engine at `/info/swagger-ui/5.36.0/`: it works without Internet access and loads nothing from a CDN. The spec URL is path-only (`<RAILS_RELATIVE_URL_ROOT>/api/<version>/info/swagger.json`) and Swagger UI ignores `?url=` / `?configUrl=` in the address bar.
