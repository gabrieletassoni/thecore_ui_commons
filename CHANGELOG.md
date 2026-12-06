# Changelog

## [3.6.0] - 2026-12-06

### Changed
- On the ATOM CI line `atom-ci/v3` (thecore_ui_commons#9, thecore ADR 0011-0016): lint (rubocop on the shared base, offences frozen in `.rubocop_todo.yml` on 2026-12-06), the Dummy app suite on PostgreSQL with a SimpleCov floor (`.coverage-floor.yml`), brakeman and bundler-audit, the gem SBOM (CycloneDX, attached to this GitHub release with its `.sha256`) and the licence report, at every push, at release and nightly. Replaces the old test-and-publish workflow. The licence gate stays report-only while spreadsheet (GPL-3.0) comes in through thecore_backend_commons' roo-xls (thecore_backend_commons#9).
- The gemspec declares `rails >= 8.1, < 8.2`: Rails 7.2 is no longer supported (every release/3 host is on Rails 8.1). The Gemfile holds only `gemspec` and the dev/test gems; its `RAILS_VERSION=7.2` switch is gone.
- `config/routes.rb` calls `ThecoreAuthCommons.oauth_vars?` directly: the `respond_to?` probe was dead, the method exists in every thecore_auth_commons this gem allows.
- The Dummy app's test database is `THECORE_UI_COMMONS_TEST_DB` (default `thecore_ui_commons_test`), created and migrated by the test helper; the suite never sees `REDIS_URL`.

### Added
- The MIT licence: `LICENSE` and `spec.license = "MIT"` (thecore_ui_commons#8).
- `docs/BEHAVIOUR_INVENTORY.md`, empty, with the classification of the optional integrations (thecore ADR 0014).

## [3.5.1] - 2026-11-30

### Changed
- `ConcernCommonApplicationController` states its CSRF strategy explicitly: `protect_from_forgery with: :null_session, prepend: true` (it was the implicit default), with a comment on why. No behaviour change (GitHub #7).

### Added
- `test/integration/forgery_null_session_test.rb`: with forgery protection on, a sign-in without a valid token sets no cookie and signs nobody in, a sign-out without a token leaves the session signed in, and a sign-in with the form's token works.

## [3.5.0] - 2026-11-25

### Removed
- The `reject_locked!` before_action on the Devise controllers. It signed a locked user out with "Your account is locked.", telling that the account exists. thecore_auth_commons 3.7.1 refuses a locked user on every login channel exactly like a wrong password, so this gem now requires `thecore_auth_commons ~> 3.7, >= 3.7.1` (private ticket 6259).

### Added
- `test/integration/locked_user_sign_in_test.rb`: a locked user on the sign-in form gets the wrong-password answer (401, same alert). The test helper now builds the test database from the engines' migrations, and the dev `Gemfile` adds `sassc-rails` to render the sign-in layout.
- CI: a rerun of the publish job after a failed tag push skips `gem push` for a version already on RubyGems and creates the tag and the release.

## [3.4.0] - 2026-11-24

### Changed
- `omniauth-rails_csrf_protection` may now be `>= 1.0, < 3`. 2.x stops using `ActiveSupport::Configurable` on Rails 8.1, so a Rails 8.1 host boots without its deprecation warning (it goes away in Rails 8.2); on Rails 7.2 it keeps the 1.x code path. Hosts locked on 1.0.x keep working unchanged.
- The dev `Gemfile` runs the suite on Rails 8.1 (`RAILS_VERSION=7.2` for a local 7.2.4 run, best effort) and no longer pins `json < 3.0` (Rails 7.2.4+ no longer passes `quirks_mode:`).

### Added
- Tests for the OmniAuth request phase CSRF check (rejected without a token, accepted with the session's token) and for a boot without the deprecation.
- CI: the gem is published only after the test suite passes on PostgreSQL 15, and each release carries its JUnit report.

## [3.3.7] - 2026-09-08

### Fixed
- Pinned `json < 3.0` in the dev `Gemfile` — json 3.0.1 (released 2026-09-07) turns ActiveSupport's `quirks_mode:` `JSON.generate` option into a hard `ArgumentError` under Rails 7.2, crashing 4 of 5 tests in `test/integration/swagger_test.rb` on every request that committed a session cookie. Test/dev tooling only, does not affect the published gem's runtime behavior.
