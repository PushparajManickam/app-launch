{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  serviceWorkerSettings: {
    serviceWorkerVersion: {{flutter_service_worker_version}}
  },
  config: {
    // The copy in this build. The default comes from a Google server.
    canvasKitBaseUrl: 'canvaskit',
  },
});
