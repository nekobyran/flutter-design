# FlutterDesign Unified MCP

FlutterDesign exposes one local stdio MCP endpoint and preserves the existing CLI automation contract.

## Entry point

`pwsh -NoProfile -File command\\Invoke-FlutterDesignMcp.ps1`

The launcher starts `tool/flutter_design_mcp_server.dart`. Upstream tools are namespaced as `flutter_design.<prefix>.<tool>`.

Static tools: `flutter_design.execute`, `flutter_design.capabilities`, `flutter_design.upstreams`, `flutter_design.refresh`, `flutter_design.sync_upstreams`.

## Aggregated upstreams

- `dart`: https://github.com/dart-lang/ai — analyzer, symbols, tests, package management and Dart/Flutter runtime tooling.
- `fmt`: https://github.com/Arenukvern/mcp_flutter — semantic snapshots, interaction, logs, screenshots, hot reload/restart and dynamic app tools.
- `devtools`: https://github.com/devstroop/flutter-devtools-mcp — VM Service/Inspector widget tree, selectors, screenshots/OCR, gestures and hot reload.
- `maestro`: https://github.com/code-growers/flutter_maestro_mcp — Flutter inspection and Maestro flows.
- `marionette`: https://github.com/leancodepl/marionette_mcp — interactive elements, tap/input/scroll, screenshots, logs and hot reload.

Unavailable optional upstreams contribute zero tools and remain visible in `flutter_design.upstreams`.

## Local install/update

Run `command\\install-flutter-design-mcp-upstreams.cmd` or `pwsh -NoProfile -File command\\Install-FlutterDesignMcpUpstreams.ps1 -Target All`.

Third-party sources are kept under `D:\\vibecoding\\sdk\\flutterdesign-mcp\\src`; compiled servers are placed under `D:\\vibecoding\\sdk\\flutterdesign-mcp\\bin`. Re-running the installer only fast-forwards clean upstream checkouts and never overwrites local upstream modifications.

Optional command overrides: `FLUTTER_DESIGN_MCP_DART_COMMAND`, `FLUTTER_DESIGN_MCP_TOOLKIT_COMMAND`, `FLUTTER_DESIGN_MCP_DEVTOOLS_COMMAND`, `FLUTTER_DESIGN_MCP_MAESTRO_COMMAND`, `FLUTTER_DESIGN_MCP_MARIONETTE_COMMAND`.

## Verification

Run `pwsh -NoProfile -File command\\Test-FlutterDesignMcp.ps1`.
