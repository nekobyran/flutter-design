# flutter_design_workspace

Desktop workspace primitives for FlutterDesign.

## Current guarantees

- Reorder tabs inside a window.
- Tear a tab into a secondary OS window through a replaceable backend.
- Keep long-lived state in `FdTabSession`, so moving between FlutterViews does not recreate the product session.
- Remove the source tab only after secondary-window creation succeeds.
- Reattach the same session and close the detached OS window transactionally.
- Keep provider-specific window APIs behind `FdDesktopTabBackend` and `runFdWorkspaceDesktopApp`.

## Important state rule

A secondary window is a separate Flutter `View` with a separate widget subtree. Flutter `Element`/`State` objects are not moved between views. State that must survive tear-off belongs in `FdTabSession` or another durable model referenced by that session.

## Desktop entrypoint

Use `runFdWorkspaceDesktopApp` instead of importing the current multi-window provider from application code.

```dart
void main() {
  runFdWorkspaceDesktopApp(
    home: (context, viewId) => const MyApp(),
  );
}
```

## Windows host requirement

The Windows runner must use the multiview_desktop shared engine rather than owning a
separate `FlutterViewController`. The host contract is:

- call `MultiViewDesktopInitializeShellIntegration()` after COM initialization;
- forward duplicate-process taskbar activations with
  `MultiViewDesktopTryForwardTaskbarMenuActivation()`;
- call `MultiViewDesktopPrepareEngine(project, hwnd)` before creating the main view;
- create the primary view with
  `MultiViewDesktopCreateMainView(hwnd, width, height, RegisterPlugins)`;
- obtain the Flutter child HWND through
  `MultiViewDesktopGetFlutterHwnd(MultiViewDesktopGetMainViewId())`;
- forward top-level messages through `MultiViewDesktopHandleWindowProc`;
- reload fonts through `MultiViewDesktopGetEngineRef()`;
- set `window.SetQuitOnClose(false)`; MVD `CloseMode` owns process shutdown.

Runner-owned MethodChannels can keep using the shared engine by wrapping
`FlutterDesktopEngineGetMessenger(MultiViewDesktopGetEngineRef())` in a
`flutter::BinaryMessengerImpl`.

The app runner in this repository implements this contract directly.

## Native cross-window drag

The current package owns tab/session/window transfer and in-window reordering. True OS-native drag transport between separate windows is a separate backend concern. FlutterDesign will validate a native drag transport (for example `super_drag_and_drop`) with the single-isolate multi-view backend before making it a required dependency.
