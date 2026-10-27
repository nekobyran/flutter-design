import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {setImmediate} from 'node:timers/promises';
import {runInThisContext} from 'node:vm';

let clock = 0;
let runAppCalled = false;
const completeBeforeBootstrap = process.argv[3] === 'complete';
const handlers = new Map();
let firstFrame;
let startup;
const assetUrl = 'http://localhost/assets/assets/logo.png';
const preload = {
  href: assetUrl,
  addEventListener(name, callback) { handlers.set(name, callback); },
};

globalThis.performance = {
  now: () => ++clock,
  mark() {},
  getEntriesByName: name =>
    completeBeforeBootstrap && name === assetUrl ? [{responseEnd: 1}] : [],
};
globalThis.window = {
  addEventListener(name, callback) {
    assert.equal(name, 'flutter-first-frame');
    firstFrame = callback;
  },
};
globalThis.document = {
  baseURI: 'http://localhost/',
  querySelector: () => null,
  querySelectorAll: () => [preload],
};
globalThis.requestAnimationFrame = callback => callback();
globalThis.fetch = () => {
  throw new Error('FastStart must leave preloaded responses for the engine');
};
globalThis._flutter = {
  loader: {
    load({onEntrypointLoaded}) {
      startup = onEntrypointLoaded({
        async initializeEngine() {
          return {
            async runApp() {
              runAppCalled = true;
              firstFrame();
            },
          };
        },
      });
    },
  },
};
console.info = () => {};

runInThisContext(readFileSync(process.argv[2], 'utf8'));
await setImmediate();
assert.equal(runAppCalled, true, 'runApp must not wait for preloads');
if (!completeBeforeBootstrap) {
  assert.equal(window.__flutterDesignFastStartMetrics.criticalAssetsMs, null,
    'readiness must wait for the preload load event');
  assert.equal(handlers.has('load'), true);
  handlers.get('load')();
} else {
  assert.equal(handlers.size, 0, 'completed preloads must not wait for a new event');
}

await startup;
assert.equal(typeof window.__flutterDesignFastStartMetrics.criticalAssetsMs,
  'number', 'readiness must be recorded after preload completion');
console.log('preload-observer-runtime:passed');
