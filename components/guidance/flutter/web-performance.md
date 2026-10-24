# Flutter Web Startup Performance

> Rule class: **conditional/ongoing**. Load this partition when Flutter Web cold start, localhost startup, blank-screen time, bootstrap latency, JS/Wasm payload, or Web first-paint behavior is part of the task.

## Package-owned FastStart

FastStart is owned by the reusable `flutter_design` package. Consumer projects should depend on the repository package and invoke its executable instead of copying bootstrap logic:

```powershell
dart run flutter_design:flutter_design_web_faststart --project-root .
```

Programmatic callers may import `package:flutter_design/web_faststart.dart` and call `FlutterWebFastStartOptimizer().optimize(...)`. The FlutterDesign CLI/MCP action remains `OptimizeWebFastStart`; it delegates to the same package implementation.

The optimizer owns its marked HTML shell/head block, the full-page viewport configuration and `web/flutter_bootstrap.js`. Viewport metadata uses Flutter's accessible full-page defaults; unknown custom bootstrap logic is not rewritten.

## Startup contract

- Measure with a **release** Web build. Debug Chrome startup is not a release-performance baseline.
- Use Flutter's supported custom bootstrap contract: `{{flutter_js}}`, `{{flutter_build_config}}`, and `_flutter.loader.load({onEntrypointLoaded})`.
- Inline the built `flutter_bootstrap.js` through `{{flutter_bootstrap_js}}` so startup does not need a separate bootstrap request.
- Paint the dependency-free HTML shell from `<head>` CSS immediately. Its browser `first-contentful-paint` is the blank-screen metric.
- Start critical-asset preloads as early hints/fetches, but **never await them before `runApp()`**. They warm the cache without extending Flutter startup.
- Keep the shell above Flutter until the `flutter-first-frame` event, then remove it on the next animation frame. This prevents a white gap during DOM-to-Flutter handoff.
- Do not wait for `window.load`.
- Treat `main()` awaits before `runApp()` as review candidates. The optimizer reports them but does not reorder business initialization.
- Keep non-first-screen modules out of the startup path where application architecture supports deferred loading.
- Use Wasm only after measurement. Do not force it globally.

## Browser viewport and keyboard

Use the public FastStart executable for the Web startup files and `AppWindowsShell` in `MaterialApp.builder` for the shared root. The official `hostElement` embedding keeps the Flutter layout stable during native browser pinch. The Web-only shell merges `visualViewport` keyboard obstruction with engine insets without accumulating them or replacing the Navigator/editor subtree. New standard-template projects include both pieces.

Verify readable compositor output after pinch, single-touch Flutter input, keyboard layout and orientation state. A scale value alone does not prove correct rendering. A simulated keyboard inset establishes layout behavior; physical IME behavior requires a device test.

## Metrics

The generated bootstrap exposes `window.__flutterDesignFastStartMetrics`:

- `bootstrapMs`
- `shellFirstRafMs`
- `firstPaintMs`
- `firstContentfulPaintMs`
- `entrypointMs`
- `engineMs`
- `runAppMs`
- `flutterFirstFrameMs`
- `shellRemovedMs`
- `criticalAssetsMs`
- `shellToFlutterHandoffMs`
- `criticalAssetsBlockRunApp` (must remain `false`)

For the blank-screen requirement, the primary gate is `firstContentfulPaintMs`: the HTML shell should appear in the first browser frame on a local/cached release load. Network-dependent Flutter first-frame time is measured separately and must not be mislabeled as blank-screen time.

## Benchmark mode

```powershell
dart run flutter_design:flutter_design_web_faststart --project-root . --benchmark
```

Benchmark mode builds release dart2js and any compatible Wasm variants exposed by the installed Flutter SDK. It records build duration, total output bytes, root startup artifacts, and self-hosted CanvasKit/Skwasm candidate bytes. It does not silently switch deployment strategy.

## Verification

For a FastStart change, record:

1. package optimizer changed files and pre-`runApp()` await report;
2. second optimizer run with zero managed-file changes;
3. package test proving inline bootstrap, non-blocking critical preloads, and `flutter-first-frame` handoff;
4. successful release Web build;
5. browser `firstContentfulPaintMs`, `flutterFirstFrameMs`, and `shellRemovedMs` on the release build;
6. JS/Wasm benchmark evidence only when selecting a renderer/build strategy.

Open-source lineage: Flutter's current Web initialization contract is authoritative. The asset-preload idea follows `VeryGoodOpenSource/flutter_web_preloader` / its successor in `very_good_templates`; use the idea, not its archived API or AssetManifest internals.
