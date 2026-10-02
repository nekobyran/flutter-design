# Flutter Web Startup Performance

> Rule class: **conditional/ongoing**. Load this partition when Flutter Web cold start, localhost startup, blank-screen time, bootstrap latency, JS/Wasm payload, or Web first-paint behavior is part of the task.

## One-shot optimizer

Use the bundled idempotent optimizer instead of hand-editing every project:

```powershell
pwsh -NoProfile -File scripts/Invoke-FlutterWebFastStart.ps1 `
  -ProjectRoot D:\path\to\flutter-app `
  -CriticalAsset assets/brand/logo.webp
```

From the FlutterDesign repository CLI/MCP contract, the equivalent action is `OptimizeWebFastStart` with `targetProjectRoot`, optional `criticalAsset[]`, and optional `benchmark`. A critical asset can be a project Flutter asset path (for example `assets/brand/logo.webp`), a `web/` source path, a browser-relative Web path, or an absolute URL. Existing project Flutter assets are translated to their deployed `assets/<source-path>` URL; existing `web/` files keep their Web-root URL.

The optimizer owns only its marked HTML shell and a `web/flutter_bootstrap.js` carrying the `flutter-design-faststart:bootstrap-v1` marker. If a project already owns an unknown custom bootstrap, stop and review it; do not replace custom loader behavior blindly.

## Startup contract

- Measure performance with a **release** Web build. `flutter run -d chrome` debug latency is not a release-performance baseline.
- Start Flutter through the supported loader hook: `_flutter.loader.load({ onEntrypointLoaded })`.
- Start `engineInitializer.initializeEngine()` immediately and preload only explicitly selected critical first-screen assets in parallel. Do not preload the entire AssetManifest.
- Do not wait for `window.load` before starting the Flutter loader.
- Keep the HTML shell dependency-free and immediately renderable. It prevents a blank screen but is not counted as a substitute for reducing real startup work.
- Treat `main()` awaits before `runApp()` as review candidates. The optimizer reports them but never moves them automatically because business-critical initialization requires semantic review.
- Keep non-first-screen modules, administration surfaces, packaging tools, analytics, and other infrequent features out of the startup path where the application architecture supports deferred loading.
- Use Wasm only after measurement. Do not force `--wasm` globally because device/browser/network conditions can make the JavaScript build faster.

## Built-in measurements

The generated bootstrap exposes `window.__flutterDesignFastStartMetrics` and logs `[FlutterWebFastStart]` with:

- `bootstrapMs`
- `entrypointMs`
- `engineMs`
- `criticalAssetsMs`
- `runAppMs`
- `postRunAppPaintMs`

`postRunAppPaintMs` is a browser-side double-`requestAnimationFrame` observation after `runApp()`; it is an approximation of post-startup paint, not Flutter engine first-frame telemetry.

The optimizer also reports pre-`runApp()` awaits from `lib/main.dart`. This is intentionally a bounded heuristic report rather than a source rewrite.

## Benchmark mode

For a project whose current Flutter toolchain supports Web release builds:

```powershell
pwsh -NoProfile -File scripts/Invoke-FlutterWebFastStart.ps1 `
  -ProjectRoot D:\path\to\flutter-app `
  -Benchmark
```

Benchmark mode builds the compatible candidates exposed by the installed Flutter SDK: release dart2js, release Wasm, and Wasm deferred loading when the current CLI advertises that option. It records build duration, total `build/web` bytes, the root app startup artifacts (`flutter_bootstrap.js`, `flutter.js`, and `main.dart.*`), and self-hosted CanvasKit/Skwasm candidate resource bytes separately. Candidate engine bytes are not presented as bytes a browser necessarily downloads. The optimizer does not silently switch the project's deployment strategy.

If the current Flutter CLI supports `--no-web-resources-cdn`, benchmark builds use it so the result is not dominated by a remote Flutter engine CDN.

## Verification

For a FastStart change, record:

1. optimizer `changedFiles` and the reported pre-`runApp()` await list;
2. second optimizer run with zero managed-file changes (idempotency);
3. a successful `flutter build web --release` after the patch;
4. JS/Wasm benchmark evidence only when a renderer/build-strategy choice is being made;
5. browser timing evidence from `__flutterDesignFastStartMetrics` when the task is specifically about perceived cold-start latency.

Open-source reference lineage: `VeryGoodOpenSource/flutter_web_preloader` (archived in 2026; its README directs new projects to the `very_good_templates` Flame Game template). Use that lineage for the asset-preload idea, not as an API contract. Flutter's supported custom bootstrap API remains the contract boundary; preload explicit critical paths and avoid depending on `AssetManifest.bin` internals.
