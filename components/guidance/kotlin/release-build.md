# Build and Release

This partition owns ongoing Kotlin/Gradle build, test, release, artifact, and delivery behavior after Complete Initialization has materialized the project identity, toolchain baseline, Android baseline, and release-signing continuity.

## Trigger Conditions

Load this reference for Gradle or Kotlin build changes, dependency/plugin upgrades, lint and test work, debug/release packaging, R8/resource shrinking, ABI packaging, artifact inspection, signing verification, or release delivery.

Do not use this partition to create or replace the one-time toolchain, package identity, edge-to-edge, or signing baseline. A requested migration of those baselines invalidates the receipt and routes back to `initialization.md`.

## Rules

### Build from the project wrapper

**Priority**: Critical  
**Scope**: All Gradle builds and checks.  
**Conditions**: A project build, lint, test, or packaging command is executed.  
**Action**: Use the repository Gradle wrapper rather than an unrelated globally installed Gradle. Keep Java/Kotlin/AGP compatibility aligned with the baseline recorded by Initialization. Prefer project scripts when they provide stricter or more complete verification. A dependency or plugin upgrade that changes the required toolchain or Android baseline invalidates the receipt and requires Complete Initialization before feature work continues.  
**Evidence**: The executed wrapper or project script, relevant task names, exit status, and any baseline-invalidating change are recorded.

### Keep dependency and compiler configuration centralized

**Priority**: High  
**Scope**: Kotlin, Compose, AndroidX, and other project dependencies.  
**Conditions**: Dependencies, compiler plugins, or Gradle plugins are added or updated.  
**Action**: Extend the project’s existing version catalog, convention plugin, buildSrc, or other canonical dependency owner instead of creating a parallel version source. Keep Kotlin and the Compose compiler plugin compatible. Remove dependencies made obsolete by the change. Do not add a framework, DI container, code generator, or multi-module split merely because it is common in other Android projects.  
**Evidence**: The canonical dependency owner contains the change, duplicate version declarations are absent, and compilation resolves without accidental duplicate libraries.

### Debug verification precedes release packaging

**Priority**: Critical  
**Scope**: Source changes and build-system changes.  
**Conditions**: Kotlin/Android source or build logic changed.  
**Action**: At minimum compile the affected Kotlin source set and run relevant unit tests and Android lint/static checks when the project supports them. For Compose or custom `View`/`Drawable` assets, compile against an Android/Compose source set rather than relying on syntax inspection. Treat missing unrelated private configuration as an environment blocker, not permission to fabricate credentials; isolate the source under test in a minimal fixture when necessary.  
**Evidence**: Exact compile/test/lint tasks and outcomes are recorded. Any skipped check has a concrete blocker and residual risk.

### Release signing fails closed

**Priority**: Critical  
**Scope**: Release variants and distributable Android artifacts.  
**Conditions**: A release APK or AAB is requested.  
**Action**: Use only the release-signing identity materialized by Complete Initialization. Never fall back to the debug signing configuration. Missing signing material, missing local credential configuration, certificate mismatch, or a changed release key is a hard failure and invalidates the initialization receipt. Do not generate a replacement key automatically. Never print, package, commit, or copy passwords, private keys, keystores, tokens, or credential-bearing local configuration into the skill, repository, logs, or release manifest.  
**Evidence**: Release signing succeeds with the expected public-certificate continuity anchor verified directly without secrets. Failure evidence identifies the missing or mismatched prerequisite without exposing credentials.

### Release builds are optimized and reproducibly inspectable

**Priority**: High  
**Scope**: Production APK/AAB output.  
**Conditions**: A production release is built.  
**Action**: Enable the project’s production code shrinking and resource shrinking where supported, use optimized ProGuard/R8 rules, and avoid shipping development-only diagnostics. Preserve required keep rules for reflection/serialization/JNI rather than disabling shrinking globally. When native code is present, preserve or separate symbols according to the project release policy. ABI splits or a universal artifact may be produced according to the project’s documented distribution target; do not silently drop a previously supported ABI.  
**Evidence**: Release task succeeds; shrinker/packaging output is inspected; supported ABI set and native-symbol handling are recorded.

### Artifacts are identified and recorded

**Priority**: High  
**Scope**: APK, AAB, mapping files, symbols, and other stable release outputs.  
**Conditions**: Stable deliverables are produced.  
**Action**: Record each deliverable path, byte size, version/build identity, variant, and ABI when applicable. Use deterministic descriptive names when the project already has a naming convention. Do not rename or overwrite unrelated historical artifacts.
**Evidence**: A release manifest or equivalent record contains the artifact metadata needed to identify each deliverable unambiguously.

### Install and launch smoke tests are part of Android delivery

**Priority**: High  
**Scope**: Deliverable APKs and installable release candidates.  
**Conditions**: A device or emulator compatible with the artifact is available.  
**Action**: Install the intended release artifact, launch its real package/activity, and perform a bounded startup smoke test. If the signing identity changed intentionally through a valid migration, document whether an uninstall is required for the first transition; otherwise an unexpected signature mismatch is a release failure. Debug-only launch success is not evidence for a release deliverable.  
**Evidence**: Device target, install result, launch result, package identity, and observed startup status are recorded.

### Build failures are classified before repair

**Priority**: High  
**Scope**: Gradle, Kotlin, Android resource, signing, and packaging failures.  
**Conditions**: A required build or verification command fails.  
**Action**: Distinguish source/compiler failures from environment or private-configuration blockers. Apply forward repair to the actual cause. Do not weaken lint, disable tests, remove signing checks, substitute debug signing, or inject fake service credentials merely to make a task green. After repair, rerun the failed check and any dependent release verification.  
**Evidence**: Failure classification, repair, retry command, and final result are recorded.

## Validation

- The repository Gradle wrapper or canonical project build script is used.
- Kotlin/Compose compiler and dependency changes remain centralized in existing project ownership.
- Affected Kotlin source compiles; relevant tests and lint/static checks run when available.
- Release signing never falls back to debug and never exposes credential material.
- Missing or changed release signing invalidates the initialization receipt and fails closed.
- Production release uses project-approved shrinking/optimization and preserves required reflection/JNI behavior.
- ABI and native-symbol behavior are explicit and do not silently reduce supported targets.
- Stable artifacts include byte size, version/build identity, variant, and ABI metadata when applicable.
- Install/launch smoke testing uses the release artifact when a compatible target is available.
- Environment blockers are isolated without fabricating private configuration or weakening required checks.
