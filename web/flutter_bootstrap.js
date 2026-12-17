{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    // Remove any pre-bootstrap viewport so Flutter can inject its own
    // without the "Found an existing <meta name=viewport>" console warning.
    document.querySelectorAll('meta[name="viewport"]').forEach(function (el) {
      el.remove();
    });

    const appRunner = await engineInitializer.initializeEngine();
    await appRunner.runApp();
  },
});
