// Starts the vendored Swagger UI on the Swagger page (app/views/info/swagger.html.erb): the spec URL
// comes from the page (path-only, UIC-006), never from the query string (queryConfigEnabled: false).
window.addEventListener('load', function () {
  var element = document.getElementById('swagger-ui');
  if (!element || typeof SwaggerUIBundle === 'undefined') return;
  SwaggerUIBundle({
    url: element.dataset.specUrl,
    dom_id: '#swagger-ui',
    deepLinking: true,
    queryConfigEnabled: false,
    presets: [SwaggerUIBundle.presets.apis, SwaggerUIStandalonePreset],
    plugins: [SwaggerUIBundle.plugins.DownloadUrl],
    layout: 'StandaloneLayout'
  });
});
