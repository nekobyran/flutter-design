# Initialization

This file owns every one-time Kotlin/Android project setup rule. Load it completely only for a new project/bootstrap, missing or stale receipt, identity/toolchain/platform migration, or release-signing migration. Do not load it during ordinary feature iteration when the receipt is valid.

## Receipt contract

Create `.kotlin-app-design-init.json` only after all required initialization verification passes. The receipt must be project-specific and must not be copied from another app or reusable template.

Required fields:

```json
{
  "schema": 1,
  "skillMarker": "kotlin-app-design@init-1",
  "state": "complete",
  "project": {
    "name": "...",
    "namespace": "...",
    "applicationId": "..."
  },
  "toolchain": {
    "compileSdk": 0,
    "targetSdk": 0,
    "minSdk": 0,
    "java": "...",
    "kotlin": "...",
    "agp": "..."
  },
  "ui": {
    "material3": true,
    "edgeToEdge": true
  },
  "releaseSigning": {
    "materialized": true,
    "debugFallbackForbidden": true
  },
  "verified": ["..."]
}
```

Extra fields are allowed. Never place passwords, private keys, tokens, keystore bytes, service-account data, or secret paths containing credentials in the receipt.

## Initialization checklist

### 1. Project identity

- Establish a stable package namespace and application id before feature work.
- Keep namespace/application id/project package directories aligned unless a deliberate migration requires otherwise.
- Configure app name, launcher identity, versioning source, supported minimum SDK, compile SDK, and target SDK explicitly.
- Avoid placeholder `com.example` identity in a real deliverable.
- Identity changes invalidate the receipt and require complete reinitialization because signing, deep links, provider authorities, persistence, shortcuts, and distribution identity may depend on it.

### 2. Toolchain baseline

- Use Kotlin DSL for new Gradle build files unless the existing project has a strong reason to remain Groovy.
- Pin compatible Android Gradle Plugin, Kotlin, Gradle wrapper, Java toolchain, compile SDK, target SDK, and min SDK versions in project-owned configuration.
- Java source/target level and Kotlin JVM target/toolchain must agree.
- Use the project wrapper (`gradlew.bat`) as the canonical Gradle entry point.
- On this user's machines, SDK/build environments belong under `D:\vibecoding\sdk` or `H:\vibecoding\sdk`; do not create a new compiler/SDK installation on C:.
- Configure UTF-8 source/build behavior.
- Centralize dependency versions with a version catalog when it materially improves an existing multi-dependency project; do not add a catalog just to wrap a tiny fixed build.

### 3. Source/module structure

Prefer the least complicated structure that preserves ownership:

```text
app/src/main/java/<package>/
├── ui/
│   ├── navigation/
│   ├── screen/
│   ├── component/
│   ├── theme/
│   └── view/        # classic View only when required
├── logic/
│   ├── model/
│   ├── network/
│   ├── dao/
│   ├── entity/
│   └── repository/
├── worker/
└── util/
```

- Do not force multi-module Clean Architecture into a small app.
- Split modules when ownership, build isolation, reuse, binary/runtime boundaries, or team boundaries justify it.
- Keep generated, build, cache, downloaded SDK, signing secrets, and machine-local files out of source control.

### 4. Compose and Material 3 baseline

For new UI, prefer Jetpack Compose + Material 3. Existing XML/View projects may remain hybrid and migrate incrementally.

- Install one application theme based on `MaterialTheme` and semantic `ColorScheme` roles.
- Treat brand accent and structural surfaces as separate inputs: seed/generated primary-secondary-tertiary roles may carry product identity, while `surface` / `surfaceContainer*` roles stay neutral or low-chroma by default so large backgrounds are not tinted by the brand seed.
- Support light/dark mode unless the product explicitly has a different requirement.
- Enable edge-to-edge window content and define the initial WindowInsets ownership strategy.
- System bars are not extra app-colored strips; backgrounds may draw behind them while interactive/readable content respects the appropriate insets.
- Establish typography and shape tokens in the theme rather than per-screen constants.
- Dynamic color may be used on supported Android devices when it fits product identity; it must not make state semantics depend on a specific wallpaper.
- Do not initialize a parallel custom component library for primitives already covered by Material 3.

### 5. Lifecycle/state baseline

- UI consumes state; business/data work does not live in Composable bodies or classic View drawing callbacks.
- Use ViewModel for screen/business state that must survive configuration change.
- Use `StateFlow` for durable observable screen state.
- Use `SharedFlow`, Channel-derived flow, or direct UI callbacks for one-shot events according to ownership; do not encode transient events as durable state flags that re-fire after recreation.
- Collect observable UI state lifecycle-aware (`collectAsStateWithLifecycle` or an equivalent lifecycle-aware collector).
- Long-running coroutines belong to lifecycle-aware scopes or explicit background work, never unbounded global scopes.

### 6. Navigation baseline

- Prefer Navigation Compose typed/serializable routes for a Compose-first app.
- Route arguments contain stable identifiers and small navigation parameters, not large mutable domain objects.
- Centralize navigation actions and safe navigation helpers when rapid double taps could duplicate destinations.
- Define system Back semantics before adding nested flows, dialogs, sheets, drawers, or master-detail behavior.

### 7. Data/persistence baseline

Materialize only the persistence mechanisms the app actually needs:

- DataStore for preferences/simple durable settings.
- Room for relational/queryable local application data.
- Repository boundary for network/database access used by screen logic.
- WorkManager for deferrable durable background work that must survive process death/restarts.
- Storage Access Framework or MediaStore for user-selected/shared files when appropriate; do not reintroduce broad legacy external-storage permissions as a shortcut.

If a mechanism is not required at initialization, do not add its dependency just because this skill mentions it.

### 8. Performance and accessibility baseline

- Set minimum touch target policy to at least 48dp for ordinary interactive controls unless a platform exception clearly applies.
- Establish content descriptions/semantics for icon-only actions and custom controls.
- Do not disable font scaling or hard-code text into Canvas when normal Text can provide semantics and localization.
- Request/display high refresh rates only through Android-supported APIs and actual display capabilities; never hard-pin rendering to 60Hz.
- Do not enable continuous animations, polling loops, or always-on recomposition as an initialization decoration.

### 9. Release signing

A production Android app must have a stable dedicated release identity.

- Materialize one release keystore/key for the application and preserve it across releases.
- Release builds must use a dedicated release signing configuration and must never fall back to `signingConfigs.debug`.
- If release signing material or required credential configuration is unavailable, release build must fail closed.
- Keep passwords/private keys/credential files out of Git even for private repositories unless an explicit secure repository policy states otherwise.
- Keep the keystore and local credential configuration in a stable project-owned secure location/backup strategy. Rebuilding an SDK environment must not silently generate a new release key.
- Keep a non-secret public signing-certificate continuity anchor in the project and compare the active keystore certificate bytes directly against it; do not require a digest/checksum mechanism. Never record secret key material.

### 10. Release/build quality gates

Provision project-appropriate commands for at least:

- Kotlin/Android compile;
- static analysis/lint;
- unit tests;
- debug build;
- release build when signing is materialized.

For production release, enable code/resource shrinking where safe, produce the intended APK/AAB/ABI outputs, keep native symbols when native code exists, and record output size/hash. Debug is a development artifact, not a release deliverable.

### 11. First verification

Before writing the receipt:

1. Run a clean-enough Kotlin compile using the project wrapper.
2. Run unit tests and lint/static analysis that exist for the initialized baseline.
3. Build a debug artifact.
4. If release signing is materialized, build/sign/verify the release artifact; otherwise verify that release signing fails closed rather than silently using debug signing.
5. Launch/smoke-test the app when the environment permits it.
6. Confirm package identity, app theme, edge-to-edge/insets, basic Back navigation, and a simple state recreation path.
7. Confirm no secret material was added to Git.
8. Only then write `.kotlin-app-design-init.json` with non-empty `verified` evidence.

## Receipt invalidation

Rerun complete Initialization when any of these becomes true:

- receipt missing, malformed, wrong schema/marker, or state not complete;
- namespace/application id/project identity changed;
- requested Android platform baseline or fundamental toolchain migration changes initialization assumptions;
- release signing is first materialized, replaced, or intentionally migrated;
- app changes between classic View-only and Compose baseline in a way that alters root theme/window/insets ownership;
- a documented future initialization schema migration requires it.

Ordinary dependency upgrades, new screens, bug fixes, repository changes, UI components, Room entities, Workers, or motion changes do not automatically require Initialization; route them to their ongoing reference instead.
