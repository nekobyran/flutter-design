# Architecture and State

Ongoing rules for native Android/Kotlin architecture, lifecycle, ViewModel state, events, and coroutines.

## UI ownership

- Composable functions and classic Views render state and emit callbacks. They do not directly call Retrofit services, Room DAOs, parse remote HTML/JSON, or own durable business workflows.
- ViewModel is the screen/business-state entry point when state must survive configuration changes or coordinate repositories.
- Keep screen UI state immutable where practical. Prefer a single coherent state model over many unrelated mutable fields when they describe one screen transaction.
- Do not put Android `Context`, View instances, NavController, Activity, Fragment, or mutable UI controllers into long-lived domain models.
- If a ViewModel needs application context, use an explicit application-safe dependency rather than leaking an Activity.

## StateFlow and events

- Durable observable state: `MutableStateFlow` privately, exposed as read-only `StateFlow`.
- One-shot effects such as toast/navigation/request-to-open-system-UI: use explicit callbacks or an event stream whose delivery semantics are deliberate. Do not model an event as `Boolean` state that can replay after recreation unless replay is intended.
- Combine/transform flows in ViewModel/repository layers when the result is business state; do not repeat equivalent merge logic in multiple screens.
- UI collection must be lifecycle-aware. Compose normally uses `collectAsStateWithLifecycle`; Views/Fragments normally collect in a `repeatOnLifecycle` block.
- Preserve loading content where appropriate. A refresh should not erase useful previous content merely because state temporarily becomes Loading.

## Coroutines

- Use structured concurrency. Work launched for a ViewModel belongs to `viewModelScope`; view-bound collection belongs to lifecycle-aware scopes; repository suspending work returns to its caller unless it owns a longer lifecycle by design.
- Never use `GlobalScope` for application features.
- Preserve `CancellationException`; broad error handlers must rethrow coroutine cancellation.
- Select dispatchers by work type. Blocking IO belongs on an IO-appropriate dispatcher; CPU-heavy parsing/transforms may use Default; UI state commits remain main-safe.
- Avoid bouncing dispatchers redundantly around libraries that already provide main-safe suspend APIs.
- Use `supervisorScope` only when sibling failure independence is intentional.
- Do not start network/database work directly from recomposition. Trigger it from ViewModel initialization, explicit intents, or effects keyed to stable inputs.

## Saved state and process recreation

- Use `rememberSaveable` for small purely local UI state that can be serialized and is truly presentation-local.
- Use `SavedStateHandle` for small ViewModel/navigation state that should survive process recreation.
- Do not put large models, bitmaps, file contents, database rows, or caches into SavedState.
- Durable user/application data belongs in DataStore/Room/files, not SavedState.

## Dependency boundaries

- Prefer constructor injection and explicit interfaces at real seams.
- Hilt/Koin/manual DI are implementation choices, not mandatory architecture. Do not introduce a DI framework into a small app merely to satisfy a pattern.
- Repository interfaces are useful when multiple implementations/testing/substitution exist; avoid one-interface-per-class ceremony when no boundary is gained.
- Keep network DTO, database entity, and UI/domain models separate when their lifecycles or schema constraints differ materially; do not create redundant mapping layers for identical tiny values without benefit.

## Error modeling

- Convert transport/parser/storage exceptions into states/errors the UI can act on at the repository/ViewModel boundary.
- Preserve enough structured cause information for diagnostics; do not make UI parse exception-message strings.
- Authentication expiry, rate limiting, connectivity, parsing/schema drift, permission denial, and not-found conditions should remain distinguishable when the product behavior differs.
- Retry belongs near the failing operation and must have bounded policy/backoff. Do not create infinite retry loops tied to recomposition.

## Validation

- Rotate/recreate a representative screen and confirm durable state survives at the intended layer.
- Verify one-shot effects do not fire again merely because the collector restarts.
- Search changed UI for direct DAO/service calls and changed coroutine code for `GlobalScope`, swallowed cancellation, or unbounded loops.
- Unit-test ViewModel state transitions for loading/success/error and race-prone intents when logic is non-trivial.
