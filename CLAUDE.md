# thecore_ui_commons — AI Context

## What this is

A Rails engine gem (v3.7.0, Rails 8.1 only: `rails >= 8.1, < 8.2` in the gemspec) that provides shared UI artifacts for all Thecore-based host applications: layouts, view partials, Sprockets assets, the charts helper extension point, and the Swagger UI page.

## Running tests

```bash
THECORE_UI_COMMONS_TEST_DB=thecore_ui_commons_test_<branch> bundle exec rake test   # full suite, as CI
bin/test test/integration/omniauth_csrf_test.rb                                     # one file
rubocop                                                                             # lint (1.93.0 + rubocop-rails 2.38.0, the line's pins)
```

The `Gemfile` holds only `gemspec` and the dev/test gems (pg, minitest 5, minitest-reporters, and the host contract `sprockets-rails` + `sassc-rails`); every runtime dependency, Rails included, is in the gemspec, so a missing one fails the Dummy app as a gemspec bug. `Gemfile.lock` is gitignored, so after a gemspec change verify with `rm Gemfile.lock && bundle install`. With `JUNIT_REPORT_DIR` set, `test/support/junit_report.rb` writes a JUnit XML report (CI).

**omniauth-rails_csrf_protection** (`~> 2.0`, the release without the `ActiveSupport::Configurable` deprecation on Rails 8.1): this gem requires it, so OmniAuth's request phase (`POST /auth/:provider`) checks the Rails CSRF token; `test/integration/omniauth_csrf_test.rb` covers the check and the clean boot.

**Locked users**: this gem does nothing about them. thecore_auth_commons (`~> 3.7, >= 3.7.1`, a direct dependency for this reason) refuses a locked user on every login channel exactly like a wrong password; `test/integration/locked_user_sign_in_test.rb` checks the sign-in form gives a locked user the wrong-password answer (401, same alert). Up to 3.4.0 a `reject_locked!` before_action signed them out with "Your account is locked." (private ticket 6259). The test helper builds the test database from the migrations the engines add to `db/migrate` (the dummy has none of its own); the dev `Gemfile` has `sassc-rails` to compile the sign-in layout's SCSS, as the host apps do (a host contract, `docs/BEHAVIOUR_INVENTORY.md`).

Tests run on **PostgreSQL only** (the sole DB target of all Thecore gems and host apps — never SQLite). `test/dummy/config/database.yml` uses the `postgresql` adapter (`PGHOST`/`PGPORT`/`PGUSER`/`PGPASSWORD`, defaulting to `db`/`5432`/`postgres`/`postgres`) with databases `thecore_ui_commons_{development,production}` and, in test, `THECORE_UI_COMMONS_TEST_DB` (default `thecore_ui_commons_test`), which the test helper creates when missing and migrates. When `DATABASE_URL` is set (the devcontainer points it at the host app's dev DB), `test/dummy/config/boot.rb` keeps its server/credentials but rewrites the database name to the same one, so no entry point (tests, `bin/rails db:*`, `db:test:prepare`) can ever touch the host's databases. No Redis: the test helper unsets `REDIS_URL`.

## Key files

| File | Purpose |
|---|---|
| `lib/thecore_ui_commons.rb` | Module entry point; requires the dependencies; Version Discovery (`swagger_api_versions`, `scan_swagger_routes`) and the vendored Swagger UI's version and path |
| `lib/thecore_ui_commons/engine.rb` | Engine; forgets the memoised Version Discovery on `after_routes_loaded` |
| `app/controllers/info_controller.rb` | Serves Swagger UI page at `/info/swagger/:version` |
| `app/views/info/swagger.html.erb` | Swagger UI view; server-rendered version nav via `content_for :version_nav` |
| `app/views/layouts/swagger.html.erb` | Minimal layout; `yield :version_nav` slot sits above `#swagger-ui` |
| `config/routes.rb` | `/info/swagger` (302 → highest discovered version, v2 when none) + `/info/swagger/:version` (404 for a version not discovered) |
| `docs/BEHAVIOUR_INVENTORY.md` | Behaviour inventory (thecore ADR 0013), Optional integrations table (ADR 0014) |
| `docs/adr/` | Architecture decisions |
| `GLOSSARY.md` | Domain glossary — canonical terms for this codebase |

## Architecture to know

**Swagger versioning** — `model_driven_api` (a separate gem, not declared here) provides `api/vN/info/swagger.json` endpoints in host apps. `ThecoreUiCommons.swagger_api_versions` scans `Rails.application.routes` on its first call for paths ending in `/api/vN/info/swagger` (optionally `(.:format)`), keeps one entry per version number sorted numerically, and memoises the list; the engine forgets it on `after_routes_loaded` (lazy first route load, code reload in development). ADR 0002 and its 2026-12-13 amendment. The controller reads this to render the Version Nav Banner server-side — no client-side probing.

**Swagger layout** — has no Bootstrap, jQuery or CDN. Swagger UI 5.36.0 is vendored in `vendor/swagger-ui` (`VENDORED.md`: source, licence, how to update) and served as is by a `Rack::Files` mount at `/info/swagger-ui/<version>`, never through Sprockets (the hosts' production CSS compressor, sassc, cannot parse its CSS). The page's own `thecore_ui_commons/swagger.{js,css}` (Sprockets) start it from `#swagger-ui[data-spec-url]` with `queryConfigEnabled: false` and `validatorUrl: null` (no online validator, #30) and hide its topbar; no inline script. `InfoController` runs `authenticate_user!`: only an active signed-in User sees the page, anyone else goes to sign-in and back (UIC-070, #30), because the spec needs a User (model_driven_api MDA-097); the Swagger UI files stay public. The spec URL is path-only (`<RAILS_RELATIVE_URL_ROOT>/api/<v>/info/swagger.json`). `params[:version]` is stripped to letters and digits, and a version that is not discovered answers 404.

**Charts** — this gem ships no chart code of its own: `thecore_ui_commons.js` puts rails_charts' ECharts on every RailsAdmin page (through thecore_ui_rails_admin), and `Helpers::ChartsHelper` is an empty module included in every view that ATOMs reopen (myshop_models, thecore_tracker_models). The `Echarts::*` config builders moved to mysensor in 3.7.0.

## Conventions

- Domain language lives in `GLOSSARY.md` — check it before introducing new terms.
- Architecture decisions live in `docs/adr/` — check before reversing a non-obvious choice.
- No comments unless the *why* is non-obvious from the code.
- No Bootstrap in the Swagger layout; keep it dependency-free.

## CI/CD — the ATOM CI line (`.github/workflows/gempush.yml`)

`.github/workflows/gempush.yml` is only a thin caller of `gabrieletassoni/thecore/.github/workflows/atom-ci.yml@atom-ci/v3` (thecore ADR 0011, thecore `docs/GUIDE.md` §4.2.3): lint on the line's rubocop base with the offences frozen in `.rubocop_todo.yml` (2026-12-06, no mass autocorrect: fix old offences when you touch the code), `rake test` in the Dummy app on PostgreSQL with the SimpleCov floor in `.coverage-floor.yml` (raise it by hand after each Behaviour inventory seam lands, never lower it), brakeman + bundler-audit, the gem SBOM and the licence report (this gem is MIT, `LICENSE`; the gate stays report-only while a dependency is not allowed: today spreadsheet, GPL-3.0, through thecore_backend_commons' roo-xls, thecore_backend_commons#9; once it is gone add `licence-gate: blocking` in the caller; an accepted exception goes in `.licence-exceptions.yml` with a note), at every push and pull request and nightly. On `release/3` the line publishes to RubyGems only when every job is green and `lib/thecore_ui_commons/version.rb` has no tag yet, and creates the GitHub release with the SBOM, its `.sha256` and the JUnit report. Accepted findings: `config/brakeman.ignore` (each with a note), `.bundler-audit.yml` (each with an expiry and a note).

Behaviour inventory (`docs/BEHAVIOUR_INVENTORY.md`, thecore ADR 0013): new behaviour starts as `confirmed` entries and tests are named after the entry id. No code for a gem outside the gemspec's dependency closure (ADR 0014): see its Optional integrations table.

Release: bump `lib/thecore_ui_commons/version.rb` and `CHANGELOG.md`, push to `release/3`; then each host app runs `bundle update thecore_ui_commons --conservative`.

## Security scanning

Configured in the GitHub repository settings, not in files:

- **CodeQL** default setup (Ruby, the Actions workflows, and JavaScript/TypeScript where the gem
  ships any): on every push to `release/3`, on pull requests and weekly. Findings: Security → Code
  scanning.
- **Secret scanning with push protection**: a push containing a recognised secret is rejected. It
  is the only check that blocks anything. If it fires on a real secret, remove it from the commit and
  rotate the secret; never bypass it.
- **Dependabot alerts and security updates**, but no `dependabot.yml`, so no routine version-bump
  pull requests. This gem commits no `Gemfile.lock`, so Dependabot only sees the gemspec and the
  workflow Actions: CVEs in the resolved Ruby dependencies are caught by `bundler-audit` in the host
  apps' pipelines, whose `Gemfile.lock` resolves every ATOM.
- CodeQL and Dependabot findings never block a release (brakeman and bundler-audit on the ATOM CI line do): GitHub notifies the owner. When one needs work, open a GitHub
  issue (see Agent skills).
- `config/brakeman.ignore` (read by the line's brakeman) records the High `ForgerySetting` on
  `ApplicationController` as a false positive: `ConcernCommonApplicationController`, included
  by `config/initializers/after_initialize.rb` in `config.to_prepare` (boot and every reload), calls `protect_from_forgery with: :null_session,
  prepend: true`. Each entry's `note` says why. `:null_session` (not `:exception`) is deliberate
  (GitHub #7): a request without a valid token runs against a throwaway session and cookie jar, so a
  forged sign-in sets no cookie and a forged sign-out ends nothing; no other cookie action changes
  state and the JSON API has no cookies. `test/integration/forgery_null_session_test.rb` pins it.

## Agent skills

### Issue tracker

Tasks, issues, bugs, tickets and specs for this repository live **only** in its GitHub Issues
(`gabrieletassoni/thecore_ui_commons`), handled with the `gh` CLI. See `docs/agents/issue-tracker.md`.

**Mandatory rule.** Whenever a skill or development work creates, reads, updates, comments on,
assigns, blocks or closes a task, issue, bug, ticket or spec (for example /to-tickets, /to-spec,
/triage, /wayfinder, /implement, /diagnosing-bugs, /code-review, closing a piece of work, a bug found
during a session), do it in this repository's GitHub Issues following `docs/agents/issue-tracker.md`.
Never use private tracker, `.scratch/` or local Markdown files as a tracker: private tracker is only for the repositories
on Bancolini's GitLab. `#123` means a GitHub issue number of this repository. If `gh` doesn't work,
stop and say so instead of falling back to another tracker.

### Triage labels

The five canonical triage roles map to GitHub labels with the same name (`needs-triage`,
`needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root, created lazily when the first
term or decision is resolved. See `docs/agents/domain.md`.

### Skills

Matt Pocock's skills come from the `mattpocock-skills` Claude Code plugin installed on the
developer's **host** (`claude plugins install mattpocock-skills`, official marketplace), never
vendored here: no `.agents/skills/`, `.claude/commands/` or `skills-lock.json`. Its `ask-matt` skill
maps how the skills connect.
