# Swagger UI, vendored

swagger-ui-dist 5.36.0 (Apache-2.0, `LICENSE` and `NOTICE` here; the bundles' third-party notices in
the `*.LICENSE.txt` files), from https://registry.npmjs.org/swagger-ui-dist/-/swagger-ui-dist-5.36.0.tgz
(sha1 d5805b115efd5406d8d3987096fcf6b31519f590). Only `swagger-ui-bundle.js`,
`swagger-ui-standalone-preset.js` and `swagger-ui.css` are kept, unchanged but for their last
`sourceMappingURL` line (the maps are not shipped).

Served as they are by `config/routes.rb` at `<RAILS_RELATIVE_URL_ROOT>/info/swagger-ui/5.36.0/<file>`,
never through the host's Sprockets: sassc's CSS compressor, which hosts use in production, cannot
parse this CSS (thecore_ui_commons#12, UIC-006). To update: replace the three files from a newer
swagger-ui-dist 5.x, update `ThecoreUiCommons::SWAGGER_UI_VERSION` and this file.
