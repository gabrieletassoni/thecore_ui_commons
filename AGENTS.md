# thecore_ui_commons — AI Context

## What this is

A Rails engine gem (v3.5.1, Rails 7.2 or 8.1; the suite runs on 8.1) that provides shared UI artifacts for all Thecore-based host applications: layouts, view partials, Sprockets assets, ECharts helpers, and Swagger versioning support.

## Running tests

```bash
bin/test                                          # full suite
bin/test test/integration/forgery_null_session_test.rb   # one file
```

Tests run on **PostgreSQL only** (the sole DB target of all Thecore gems and host apps — never SQLite). `test/dummy/config/database.yml` uses the `postgresql` adapter (`PGHOST`/`PGPORT`/`PGUSER`/`PGPASSWORD`, defaulting to `db`/`5432`/`postgres`/`postgres`) with databases `thecore_ui_commons_{development,test,production}`. When `DATABASE_URL` is set (the devcontainer points it at the host app's dev DB), `test/dummy/config/boot.rb` keeps its server/credentials but rewrites the database name to `thecore_ui_commons_<RAILS_ENV>`, so no entry point (tests, `bin/rails db:*`, `db:test:prepare`) can ever touch the host's databases. One-time setup: `cd test/dummy && RAILS_ENV=test bin/rails db:create`. Full suite: `bin/test`.

## Key files

| File | Purpose |
|---|---|
| `lib/thecore_ui_commons.rb` | Module entry point; declares `mattr_accessor :swagger_api_versions` |
| `lib/thecore_ui_commons/engine.rb` | Engine; `config.after_initialize` scans routes and sets `swagger_api_versions` |
| `app/controllers/info_controller.rb` | Serves Swagger UI page at `/info/swagger/:version` |
| `app/views/info/swagger.html.erb` | Swagger UI view; server-rendered version nav via `content_for :version_nav` |
| `app/views/layouts/swagger.html.erb` | Minimal layout; `yield :version_nav` slot sits above `#swagger-ui` |
| `config/routes.rb` | `/info/swagger` (301 → v2) + `/info/swagger/:version` |
| `docs/adr/` | Architecture decisions |
| `GLOSSARY.md` | Domain glossary — canonical terms for this codebase |

## Architecture to know

**Swagger versioning** — `model_driven_api` (a separate gem, not declared here) provides `api/vN/info/swagger.json` endpoints in host apps. At startup, `config.after_initialize` scans `Rails.application.routes` for paths matching `api/vN/info/swagger`, extracts the version identifiers, sorts them numerically, and stores them in `ThecoreUiCommons.swagger_api_versions`. The controller reads this to render the Version Nav Banner server-side — no client-side probing.

**Swagger layout** — has no Bootstrap or jQuery. The Swagger UI topbar is hidden via CSS (`display: none`). Custom CSS only. The `params[:version]` value is sanitized (`gsub(/[^a-zA-Z0-9]/, '')`) before use in URLs or JS.

**ECharts helpers** — plain Ruby classes in `lib/echarts/` (`Vector`, `MultipleVectors`, `Binary`, `BinarySeries`, `Speedometer`, `Map`). They return Apache ECharts-compatible config hashes. Host apps call them server-side and pass the result to the frontend.

## Conventions

- Domain language lives in `GLOSSARY.md` — check it before introducing new terms.
- Architecture decisions live in `docs/adr/` — check before reversing a non-obvious choice.
- No comments unless the *why* is non-obvious from the code.
- No Bootstrap in the Swagger layout; keep it dependency-free.

## Security scanning and agent skills

See the "Security scanning" and "Agent skills" sections of `CLAUDE.md`. Issues live in this repository's GitHub Issues (`docs/agents/issue-tracker.md`), and the skills come from the `mattpocock-skills` plugin on the host, never vendored here.
