import 'dart:convert';

const String flutterWebFastStartMarker =
    'flutter-design-faststart:bootstrap-v2';

String buildFastStartBootstrap(List<String> assets) {
  final assetJson = jsonEncode(assets);
  return r'''"use strict";
// flutter-design-faststart:bootstrap-v2
{{flutter_js}}
{{flutter_build_config}}

const flutterDesignFastStart = (() => {
  const marks = Object.create(null);
  const criticalAssets = __CRITICAL_ASSETS__;

  function mark(name) {
    marks[name] = performance.now();
    performance.mark("flutter-design-faststart:" + name);
  }

  function paintTime(name) {
    const entry = performance.getEntriesByName(name, "paint")[0];
    return entry ? entry.startTime : null;
  }

  async function preloadCriticalAssets() {
    if (criticalAssets.length === 0) {
      mark("criticalAssetsReady");
      return;
    }
    await Promise.allSettled(
      criticalAssets.map((asset) => {
        const url = new URL(asset, document.baseURI).href;
        // The generated HTML owns these preloads. Observe completion without
        // consuming their responses: Flutter must read the preloaded bytes.
        if (performance.getEntriesByName(url, "resource").length > 0) {
          return Promise.resolve();
        }
        const preload = Array.from(
          document.querySelectorAll('link[rel="preload"]'),
        ).find((link) => link.href === url);
        return new Promise((resolve, reject) => {
          preload.addEventListener("load", resolve, { once: true });
          preload.addEventListener("error", reject, { once: true });
        });
      }),
    );
    mark("criticalAssetsReady");
    report();
  }

  function finishShell() {
    const shell = document.querySelector("#flutter-faststart-shell");
    if (shell) {
      shell.setAttribute("data-ready", "true");
      shell.remove();
    }
  }

  function armFirstFrameHandoff() {
    return new Promise((resolve) => {
      window.addEventListener(
        "flutter-first-frame",
        () => {
          mark("flutterFirstFrame");
          requestAnimationFrame(() => {
            mark("shellRemoved");
            finishShell();
            report();
            resolve();
          });
        },
        { once: true },
      );
    });
  }

    function observeShellPaint() {
    requestAnimationFrame(() => {
      mark("shellFirstRaf");
      report();
    });
    if ("PerformanceObserver" in window) {
      const observer = new PerformanceObserver(() => report());
      observer.observe({ type: "paint", buffered: true });
    }
  }

  function report() {
    const snapshot = {
      bootstrapMs: marks.bootstrap ?? null,
      shellFirstRafMs: marks.shellFirstRaf ?? null,
      firstPaintMs: paintTime("first-paint"),
      firstContentfulPaintMs: paintTime("first-contentful-paint"),
      entrypointMs: marks.entrypointLoaded ?? null,
      engineMs: marks.engineInitialized ?? null,
      runAppMs: marks.runAppResolved ?? null,
      flutterFirstFrameMs: marks.flutterFirstFrame ?? null,
      shellRemovedMs: marks.shellRemoved ?? null,
      criticalAssetsMs: marks.criticalAssetsReady ?? null,
      shellToFlutterHandoffMs:
        marks.shellRemoved != null && marks.flutterFirstFrame != null
          ? marks.shellRemoved - marks.flutterFirstFrame
          : null,
      criticalAssetsBlockRunApp: false,
    };
    window.__flutterDesignFastStartMetrics = snapshot;
    console.info("[FlutterWebFastStart]", snapshot);
    return snapshot;
  }

  return {
    armFirstFrameHandoff,
    mark,
    observeShellPaint,
    preloadCriticalAssets,
    report,
  };
})();

window.__flutterDesignFastStart = flutterDesignFastStart;
flutterDesignFastStart.mark("bootstrap");
flutterDesignFastStart.observeShellPaint();

const flutterDesignCriticalAssetsFuture =
  flutterDesignFastStart.preloadCriticalAssets();
const flutterDesignFirstFrameFuture =
  flutterDesignFastStart.armFirstFrameHandoff();

_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    flutterDesignFastStart.mark("entrypointLoaded");
    const appRunner = await engineInitializer.initializeEngine({
      hostElement: document.querySelector("#flutter-design-host"),
    });
    flutterDesignFastStart.mark("engineInitialized");
    await appRunner.runApp();
    flutterDesignFastStart.mark("runAppResolved");
    flutterDesignFastStart.report();
    await flutterDesignFirstFrameFuture;
    await flutterDesignCriticalAssetsFuture;
    flutterDesignFastStart.report();
  },
});
'''
      .replaceAll('__CRITICAL_ASSETS__', assetJson);
}

String updateFastStartIndexHtml(String current, List<String> assets) {
  final newline = current.contains('\r\n') ? '\r\n' : '\n';
  // Custom-element embedding does not apply Flutter's full-page viewport meta.
  // Keep the official accessible configuration, replacing existing viewport
  // tags just as FullPageEmbeddingStrategy does.
  var updated = current.replaceAll(
    RegExp(
      r'''<meta\b(?=[^>]*\bname\s*=\s*["']viewport["'])[^>]*>''',
      caseSensitive: false,
    ),
    '',
  );
  final head = _headBlock(assets, newline);
  final headPattern = RegExp(
    r'(?:\r?\n)?<!-- flutter-design-faststart:head-begin -->.*?'
    r'<!-- flutter-design-faststart:head-end -->',
    dotAll: true,
  );
  updated = updated.replaceFirst(headPattern, '');
  final headElement = RegExp(
    r'<head\b[^>]*>',
    caseSensitive: false,
  ).firstMatch(updated);
  if (headElement == null) {
    throw StateError('web/index.html does not contain a <head> element.');
  }
  // Relative preload URLs must resolve against Flutter's configured base.
  final baseElement = RegExp(
    r'<base\b[^>]*>',
    caseSensitive: false,
  ).firstMatch(updated);
  final headInsertion = baseElement?.end ?? headElement.end;
  updated = updated.replaceRange(headInsertion, headInsertion, newline + head);

  final shell = _shellBlock(newline);
  final shellPattern = RegExp(
    r'<!-- flutter-design-faststart:begin -->.*?'
    r'<!-- flutter-design-faststart:end -->',
    dotAll: true,
  );
  if (shellPattern.hasMatch(updated)) {
    updated = updated.replaceFirst(shellPattern, shell);
  } else {
    final match = RegExp(
      r'<body\b[^>]*>',
      caseSensitive: false,
    ).firstMatch(updated);
    if (match == null) {
      throw StateError('web/index.html does not contain a <body> element.');
    }
    updated = updated.replaceRange(match.end, match.end, newline + shell);
  }

  final removable = <RegExp>[
    RegExp(
      r'<script\b[^>]*\bsrc\s*=\s*["'
      '][^"'
      ']*'
      r'flutter_bootstrap\.js["'
      '][^>]*>s*</script>',
      caseSensitive: false,
      dotAll: true,
    ),
    RegExp(
      r'<script\b[^>]*\bsrc\s*=\s*["'
      '][^"'
      ']*'
      r'flutter\.js["'
      '][^>]*>s*</script>',
      caseSensitive: false,
      dotAll: true,
    ),
    RegExp(
      r'<script\b(?![^>]*\bsrc=)[^>]*>.*?'
      r'window\.addEventListener\s*\(\s*["'
      ']load["'
      ']'
      r'.*?_flutter\.loader\..*?</script>',
      caseSensitive: false,
      dotAll: true,
    ),
    RegExp(
      r'<script\b[^>]*>\s*\{\{flutter_bootstrap_js\}\}\s*</script>',
      caseSensitive: false,
      dotAll: true,
    ),
  ];
  for (final pattern in removable) {
    updated = updated.replaceAll(pattern, '');
  }

  final bodyClose = RegExp(
    r'</body\s*>',
    caseSensitive: false,
  ).firstMatch(updated);
  if (bodyClose == null) {
    throw StateError('web/index.html does not contain a </body> element.');
  }
  final before = updated.substring(0, bodyClose.start).trimRight();
  final after = updated.substring(bodyClose.start);
  return '$before$newline  <script>{{flutter_bootstrap_js}}</script>$newline$after';
}

String _headBlock(List<String> assets, String newline) {
  final lines = <String>[
    '<!-- flutter-design-faststart:head-begin -->',
    '<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=5.0">',
    '<meta name="color-scheme" content="light dark">',
    '<style id="flutter-design-faststart-style">',
    '  :root { color-scheme: light dark; --flutter-faststart-surface: #fffbfe; --flutter-faststart-on-surface: #1c1b1f; --flutter-faststart-primary: #6750a4; --flutter-faststart-secondary-container: #e8def8; }',
    '  @media (prefers-color-scheme: dark) { :root { --flutter-faststart-surface: #1c1b1f; --flutter-faststart-on-surface: #e6e1e5; --flutter-faststart-primary: #d0bcff; --flutter-faststart-secondary-container: #4a4458; } }',
    '  html, body { margin: 0; width: 100%; height: 100%; background: var(--flutter-faststart-surface); color: var(--flutter-faststart-on-surface); }',
    // Flutter sets touch-action:none on the body or embedded flutter-view.
    // Allow browser pinch zoom while keeping one-finger gestures in Flutter.
    // Scrollable semantics nodes set none again when accessibility is enabled.
    '  html, body, #flutter-design-host, flutter-view, flt-semantics { touch-action: pinch-zoom !important; }',
    // Text semantics use native scrolling inputs. Their own touch-action is
    // resolved before the Flutter ancestor at the nearest scroll container.
    '  flutter-view textarea, flutter-view input { touch-action: pinch-zoom !important; }',
    // Full-page Flutter uses visualViewport dimensions on mobile. Pinching then
    // shrinks its canvas a second time. The official embedded-view API measures
    // this layout viewport host instead, leaving browser zoom in control.
    '  #flutter-design-host { position: absolute; top: 0; left: 0; width: 100vw; height: 100dvh; overflow: hidden; }',
    '  #flutter-faststart-shell { position: fixed; inset: 0; z-index: 2147483647; display: grid; place-items: center; background: var(--flutter-faststart-surface); color: var(--flutter-faststart-on-surface); font: 600 14px/1.4 system-ui, -apple-system, "Segoe UI", sans-serif; }',
    '  #flutter-faststart-shell .flutter-faststart-content { display: flex; flex-direction: column; align-items: center; gap: 14px; }',
    '  #flutter-faststart-shell .flutter-faststart-indicator { width: 48px; height: 48px; animation: flutter-faststart-rotate 1.15s linear infinite; transform-origin: center; }',
    '  #flutter-faststart-shell .flutter-faststart-wave-track { fill: none; stroke: var(--flutter-faststart-secondary-container); stroke-width: 4; stroke-linecap: round; stroke-linejoin: round; }',
    '  #flutter-faststart-shell .flutter-faststart-wave { fill: none; stroke: var(--flutter-faststart-primary); stroke-width: 4; stroke-linecap: round; stroke-linejoin: round; stroke-dasharray: 34 66; animation: flutter-faststart-wave 1.45s linear infinite; }',
    '  #flutter-faststart-shell .flutter-faststart-label { color: var(--flutter-faststart-on-surface); font: inherit; letter-spacing: 0; }',
    '  @keyframes flutter-faststart-rotate { to { transform: rotate(360deg); } }',
    '  @keyframes flutter-faststart-wave { to { stroke-dashoffset: -100; } }',
    '  @media (prefers-reduced-motion: reduce) { #flutter-faststart-shell .flutter-faststart-indicator, #flutter-faststart-shell .flutter-faststart-wave { animation: none; } }',
    '</style>',
    ...assets.map(_preloadLink),
    '<!-- flutter-design-faststart:head-end -->',
  ];
  return lines.join(newline);
}

String _shellBlock(String newline) {
  return <String>[
    '<!-- flutter-design-faststart:begin -->',
    '<div id="flutter-design-host"></div>',
    '<div id="flutter-faststart-shell" role="status" aria-live="polite">',
    '  <div class="flutter-faststart-content">',
    '    <svg class="flutter-faststart-indicator" viewBox="0 0 64 64" aria-hidden="true">',
    '      <path class="flutter-faststart-wave-track" d="M 32.00 10.00 L 34.29 8.70 L 36.68 8.46 L 38.80 9.59 L 40.42 11.67 L 41.70 13.84 L 43.11 15.37 L 45.06 16.09 L 47.56 16.44 L 50.10 17.15 L 51.96 18.67 L 52.65 20.96 L 52.33 23.58 L 51.70 26.02 L 51.62 28.10 L 52.49 29.98 L 54.00 32.00 L 55.30 34.29 L 55.54 36.68 L 54.41 38.80 L 52.33 40.42 L 50.16 41.70 L 48.63 43.11 L 47.91 45.06 L 47.56 47.56 L 46.85 50.10 L 45.33 51.96 L 43.04 52.65 L 40.42 52.33 L 37.98 51.70 L 35.90 51.62 L 34.02 52.49 L 32.00 54.00 L 29.71 55.30 L 27.32 55.54 L 25.20 54.41 L 23.58 52.33 L 22.30 50.16 L 20.89 48.63 L 18.94 47.91 L 16.44 47.56 L 13.90 46.85 L 12.04 45.33 L 11.35 43.04 L 11.67 40.42 L 12.30 37.98 L 12.38 35.90 L 11.51 34.02 L 10.00 32.00 L 8.70 29.71 L 8.46 27.32 L 9.59 25.20 L 11.67 23.58 L 13.84 22.30 L 15.37 20.89 L 16.09 18.94 L 16.44 16.44 L 17.15 13.90 L 18.67 12.04 L 20.96 11.35 L 23.58 11.67 L 26.02 12.30 L 28.10 12.38 L 29.98 11.51 L 32.00 10.00 Z"/>',
    '      <path class="flutter-faststart-wave" pathLength="100" d="M 32.00 10.00 L 34.29 8.70 L 36.68 8.46 L 38.80 9.59 L 40.42 11.67 L 41.70 13.84 L 43.11 15.37 L 45.06 16.09 L 47.56 16.44 L 50.10 17.15 L 51.96 18.67 L 52.65 20.96 L 52.33 23.58 L 51.70 26.02 L 51.62 28.10 L 52.49 29.98 L 54.00 32.00 L 55.30 34.29 L 55.54 36.68 L 54.41 38.80 L 52.33 40.42 L 50.16 41.70 L 48.63 43.11 L 47.91 45.06 L 47.56 47.56 L 46.85 50.10 L 45.33 51.96 L 43.04 52.65 L 40.42 52.33 L 37.98 51.70 L 35.90 51.62 L 34.02 52.49 L 32.00 54.00 L 29.71 55.30 L 27.32 55.54 L 25.20 54.41 L 23.58 52.33 L 22.30 50.16 L 20.89 48.63 L 18.94 47.91 L 16.44 47.56 L 13.90 46.85 L 12.04 45.33 L 11.35 43.04 L 11.67 40.42 L 12.30 37.98 L 12.38 35.90 L 11.51 34.02 L 10.00 32.00 L 8.70 29.71 L 8.46 27.32 L 9.59 25.20 L 11.67 23.58 L 13.84 22.30 L 15.37 20.89 L 16.09 18.94 L 16.44 16.44 L 17.15 13.90 L 18.67 12.04 L 20.96 11.35 L 23.58 11.67 L 26.02 12.30 L 28.10 12.38 L 29.98 11.51 L 32.00 10.00 Z"/>',
    '    </svg>',
    '    <div class="flutter-faststart-label">Loading…</div>',
    '  </div>',
    '</div>',
    '<!-- flutter-design-faststart:end -->',
  ].join(newline);
}

String _preloadLink(String asset) {
  final escaped = _escapeAttribute(asset);
  final lower = asset.toLowerCase().split('?').first;
  if (RegExp(r'\.(png|jpe?g|webp|gif|avif|svg)$').hasMatch(lower)) {
    return '<link rel="preload" href="$escaped" as="image" fetchpriority="high">';
  }
  // Flutter reads font bytes with fetch; CSS font preloads have a different
  // request destination and cannot satisfy that request.
  return '<link rel="preload" href="$escaped" as="fetch" crossorigin>';
}

String _escapeAttribute(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('"', '&quot;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');
