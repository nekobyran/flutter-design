# Data, Persistence, Networking, and Background Work

Ongoing rules for repositories, parsing, Room, DataStore, files, WorkManager, and durable operations.

## Repository and network boundary

- UI does not access Retrofit/OkHttp services or Room DAOs directly. ViewModel/use-case code talks to repositories or another explicit data boundary.
- Service creation, interceptors, DNS/proxy/cookie policy, serialization, and transport configuration stay centralized rather than rebuilt per request.
- Parser/mapper code converts remote payloads/HTML into validated models and returns explicit failures for schema drift instead of silently manufacturing plausible data.
- Preserve coroutine cancellation through network/parser error wrappers.
- Avoid logging credentials, cookies, authorization headers, signed URLs, private query data, or full user payloads.
- Timeouts, retries, caching, redirects, and certificate/TLS behavior require explicit product/security reasoning; do not cargo-cult an interceptor stack from another app.

## Room

- Room entities represent the persisted schema; UI models need not mirror them when UI shape differs.
- DAO operations expose `Flow` for observable queries and `suspend` methods for one-shot work where appropriate.
- Database access does not occur in Composable bodies.
- Schema migrations are explicit and tested. Do not use destructive migration for user-owned data unless data loss is an accepted product decision.
- Enforce keys/uniqueness at the appropriate database/business layer rather than relying on UI de-duplication.
- High-frequency progress/state updates must be throttled/batched enough to avoid unnecessary database writes and Flow invalidation storms.
- Transactions group operations that must be atomic from the application's perspective.

## DataStore and settings

- Use DataStore rather than new SharedPreferences code for modern persistent settings unless maintaining existing code makes migration unjustified.
- Keep settings keys/types centralized behind a small repository/configuration boundary.
- UI settings screens display/edit preferences; feature modules read those preferences through their ownership boundary rather than duplicating keys.
- Do not store large blobs, database-like collections, secrets requiring hardware-backed protection, or complex relational data in Preferences DataStore.

## Files and storage

- Use Storage Access Framework for user-selected documents/directories and MediaStore for shared media where applicable. Standard single-file selection uses `ActivityResultContracts.OpenDocument` (the reusable `AppFilePicker.kt` wrapper is available); return the provider `Uri` instead of manufacturing filesystem paths.
- Persist URI permission when a long-lived SAF URI must survive restart and the provider permits it. Persistence must be an explicit product decision after selection, not an unconditional picker side effect.
- Application-owned "more ways to open" UI uses `PackageManager.queryIntentActivities` for an `ACTION_VIEW` content-URI intent, renders the returned handlers in the app, then launches the selected explicit `ComponentName`; do not invoke the system chooser when the product specifically requires its own handler list.
- On Android 11+, declare only the `<queries>` intent visibility needed for the MIME types the app enumerates. Share app-private files through `FileProvider`/content URIs with temporary read permission; never expose raw `file://` URIs.
- Treat external URIs/files as untrusted input: validate size/type/name/content assumptions before parsing or copying.
- Avoid broad legacy external-storage permissions when scoped APIs can satisfy the requirement.
- Use app-private files/cache for internal data; cache must be disposable and must not be the sole copy of user-owned durable content.
- Perform file IO off the main thread and stream large content rather than loading it all into memory.

## WorkManager and durable work

Use WorkManager for deferrable work that must remain scheduled across process death/reboot according to platform guarantees: uploads, downloads, periodic sync, maintenance, update checks, etc.

- Encode only small identifiers/parameters in Work `Data`; durable payloads belong in database/files.
- Define constraints (network, charging, idle) only when semantically required.
- Use unique work names/policies when duplicate scheduling would be incorrect.
- Long-running user-visible work uses foreground execution/notification as required by Android policy.
- Worker retry results must distinguish transient failure from permanent failure and should use bounded backoff.
- UI observes durable state from repository/database rather than trusting an Activity-owned in-memory progress object.
- Do not use WorkManager for immediate in-process work that should simply be a coroutine.

## Downloads and progress

- Separate download request identity, remote metadata, local destination, progress, and terminal state.
- Persist enough durable state to recover/diagnose interrupted work when recovery is a product requirement.
- Throttle progress persistence/notification updates; per-byte database writes are a defect.
- Verify available space and destination permissions before expensive work when practical.
- Atomic/temporary-file rename patterns should prevent a partial file from masquerading as a completed artifact.
- Hash/signature verification belongs before marking trusted downloadable content as complete when integrity matters.

## Security-sensitive local data

- Do not store API secrets, long-lived tokens, passwords, or signing secrets in plain source/resources/preferences.
- Use Android Keystore-backed mechanisms or an appropriately designed authenticated storage path for sensitive local secrets when required.
- Screenshots/logs/crash breadcrumbs should not expose sensitive values.
- WebView cookies/session handling, if used, must have explicit lifecycle/domain/security boundaries; do not treat WebView as a generic credential-extraction mechanism.

## Validation

- Unit/integration-test parser behavior for malformed/changed input and verify cancellation is not swallowed.
- Test Room migrations from supported historical schemas and exercise unique-key/conflict behavior.
- Test process/restart behavior for critical Workers and durable progress.
- Exercise denied/revoked SAF permission and missing-file paths.
- Inspect logs/build artifacts for accidental credential material before delivery.
