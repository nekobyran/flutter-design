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
      criticalAssets.map((asset) =>
        fetch(new URL(asset, document.baseURI), { cache: "force-cache" }),
      ),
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
    const appRunner = await engineInitializer.initializeEngine();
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
  var updated = current;
  final head = _headBlock(assets, newline);
  final headPattern = RegExp(
    r'<!-- flutter-design-faststart:head-begin -->.*?'
    r'<!-- flutter-design-faststart:head-end -->',
    dotAll: true,
  );
  if (headPattern.hasMatch(updated)) {
    updated = updated.replaceFirst(headPattern, head);
  } else {
    final match = RegExp(
      r'<head\b[^>]*>',
      caseSensitive: false,
    ).firstMatch(updated);
    if (match == null) {
      throw StateError('web/index.html does not contain a <head> element.');
    }
    updated = updated.replaceRange(match.end, match.end, newline + head);
  }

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
    '<meta name="color-scheme" content="light dark">',
    '<style id="flutter-design-faststart-style">',
    '  html, body { margin: 0; min-width: 100%; min-height: 100%; background: Canvas; color: CanvasText; }',
    '  #flutter-faststart-shell { position: fixed; inset: 0; z-index: 2147483647; display: grid; place-items: center; background: Canvas; color: CanvasText; font: 500 14px/1.4 system-ui, -apple-system, "Segoe UI", sans-serif; }',
    '  #flutter-faststart-shell .flutter-faststart-content { display: flex; flex-direction: column; align-items: center; gap: 12px; }',
    '  #flutter-faststart-shell .flutter-faststart-indicator { width: 32px; height: 32px; animation: flutter-faststart-spin .8s linear infinite; transform-origin: center; }',
    '  #flutter-faststart-shell .flutter-faststart-label { font: inherit; }',
    '  @keyframes flutter-faststart-spin { to { transform: rotate(360deg); } }',
    '  @media (prefers-reduced-motion: reduce) { #flutter-faststart-shell .flutter-faststart-indicator { animation: none; } }',
    '</style>',
    ...assets.map(_preloadLink),
    '<!-- flutter-design-faststart:head-end -->',
  ];
  return lines.join(newline);
}

String _shellBlock(String newline) {
  return <String>[
    '<!-- flutter-design-faststart:begin -->',
    '<div id="flutter-faststart-shell" role="status" aria-live="polite">',
    '  <div class="flutter-faststart-content">',
    '    <svg class="flutter-faststart-indicator" viewBox="0 0 32 32" aria-hidden="true"><circle cx="16" cy="16" r="13" fill="none" stroke="currentColor" stroke-opacity=".18" stroke-width="3"/><path d="M16 3a13 13 0 0 1 13 13" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round"/></svg>',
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
  if (RegExp(r'\.(woff2?|ttf|otf)$').hasMatch(lower)) {
    final type = lower.endsWith('.woff2')
        ? 'font/woff2'
        : lower.endsWith('.woff')
        ? 'font/woff'
        : lower.endsWith('.otf')
        ? 'font/otf'
        : 'font/ttf';
    return '<link rel="preload" href="$escaped" as="font" type="$type" crossorigin>';
  }
  return '<link rel="preload" href="$escaped" as="fetch" crossorigin>';
}

String _escapeAttribute(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('"', '&quot;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');
