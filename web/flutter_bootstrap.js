"use strict";
// flutter-design-faststart:bootstrap-v2
{{flutter_js}}
{{flutter_build_config}}

const flutterDesignFastStart = (() => {
  const marks = Object.create(null);
  const criticalAssets = [];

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
