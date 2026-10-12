# FlutterDesign Unified MCP

FlutterDesign exposes one local stdio MCP endpoint and preserves the existing CLI automation contract.

## Entry point

`pwsh -NoProfile -File command\\Invoke-FlutterDesignMcp.ps1`

The launcher starts `tool/flutter_design_mcp_server.dart`. Upstream tools are namespaced as `flutter_design.<prefix>.<tool>`.

MCP server version: **2.1.0**. Eight owned tools: `flutter_design.execute`, `flutter_design.capabilities`, `flutter_design.upstreams`, `flutter_design.refresh`, `flutter_design.sync_upstreams`, `flutter_design.components`, `flutter_design.reference_links`, and `flutter_design.doctor`.

`components` reads the canonical 49-component index and selection policy;
`reference_links` reads the upstream configuration; `doctor` reports local
SDK paths, upstream availability and sanitized diagnostics.

## Aggregated upstreams

- `dart`: https://github.com/dart-lang/ai — analyzer, symbols, tests, package management and Dart/Flutter runtime tooling.
- `toolkit` (tool prefix `fmt`): https://github.com/Arenukvern/mcp_flutter — semantic snapshots, interaction, logs, screenshots, hot reload/restart and dynamic app tools.
- `devtools`: https://github.com/devstroop/flutter-devtools-mcp — VM Service/Inspector widget tree, selectors, screenshots/OCR, gestures and hot reload.
- `maestro`: https://github.com/code-growers/flutter_maestro_mcp — Flutter inspection and Maestro flows.
- `marionette`: https://github.com/leancodepl/marionette_mcp — interactive elements, tap/input/scroll, screenshots, logs and hot reload.

Unavailable optional upstreams contribute zero tools and remain visible in `flutter_design.upstreams`.

The current actual configuration has 22 tools: eight owned tools and 14 from
the official Dart server. Third-party references do not imply that those
servers are installed or available.

## Resources and consumer Roots

Eight owned resources expose the component index, selection policy, reference
links, root Skill, controls/navigation, pages/layout, architecture/theme and
upstream configuration. `flutter-design://skill/{section}` is the local
resource template. Upstream resources use
`flutter-design+<prefix>://<encoded-upstream-uri>`; RFC 6570 placeholders and
the namespace in returned `contents[].uri` are preserved.

Consumer Roots use standard `file:` URIs. The server requests them after
`notifications/initialized`, forwards upstream Roots requests with their
original IDs, and continues reading responses during long-running calls.

The official Dart server can list zero resources until a real Flutter runtime
is connected through DTD. A live test connected the actual SDK server and read
one `runtime-errors://0` resource containing 20,000 characters. The controlled
test application deliberately produced the error; this is separate from the
protocol fixtures.

## Local install/update

Run `command\\install-flutter-design-mcp-upstreams.cmd` or `pwsh -NoProfile -File command\\Install-FlutterDesignMcpUpstreams.ps1 -Target All`.

Third-party sources are kept under `D:\\vibecoding\\sdk\\flutterdesign-mcp\\src`; compiled servers are placed under `D:\\vibecoding\\sdk\\flutterdesign-mcp\\bin`. Re-running the installer only fast-forwards clean upstream checkouts and never overwrites local upstream modifications.

Optional command overrides: `FLUTTER_DESIGN_MCP_DART_COMMAND`, `FLUTTER_DESIGN_MCP_TOOLKIT_COMMAND`, `FLUTTER_DESIGN_MCP_DEVTOOLS_COMMAND`, `FLUTTER_DESIGN_MCP_MAESTRO_COMMAND`, `FLUTTER_DESIGN_MCP_MARIONETTE_COMMAND`.

## Verification

```powershell
pwsh -NoProfile -File command/Test-FlutterDesignMcp.ps1
pwsh -NoProfile -File command/Test-FlutterDesignMcp.ps1 -RealUpstreams
# Connect only to the task-owned debug application with a known layout error.
pwsh -NoProfile -File command/Test-FlutterDesignMcpRuntime.ps1 -DtdUri $dtdUri -RestartRuntime
```

`-RealUpstreams` uses the real official Dart process; other upstreams still use
normal/missing/exiting fixtures. The runtime test uses the actual configuration.
Reports retain counts and resource metadata, never DTD credentials or error
contents. See [the completed transfer document](FlutterDesign_MCP_Skill_Transfer.md)
for scope, package consumption, Skill rules and evidence. Formal v1.4.1 release
status is tracked separately from the MCP acceptance.
