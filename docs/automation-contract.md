# FlutterDesign MCP + CLI automation contract

FlutterDesign exposes one versioned automation contract through two transports:

- CLI: `pwsh -NoProfile -File command/Invoke-FlutterClient.ps1`
- MCP stdio: `pwsh -NoProfile -File command/Invoke-FlutterDesignMcp.ps1`

Both adapters call `command/FlutterDesign.Automation.psm1`. The JSON Schema is
`command/flutter-design-contract.json`; its current contract version is `1.0.0`.

## Actions

`Capabilities`, `Analyze`, `Test`, `BuildAndroidRelease`,
`BuildAndroidReleaseSlim`, `BuildWindowsDebug`, `BuildWindowsRelease`,
`BuildWebDebug`, `BuildAllDebug`, and `RunWindowsDebug`.

`Test` accepts project-relative `testPath` values. Parent traversal and absolute
paths are rejected. Shared request fields are `requestId`, `model`, `reasoning`,
`timeoutSeconds`, and `dryRun`. An aggregate Flutter test-host disconnect is
recovered by rerunning only the affected test files in isolation; the initial run
and recovery share the same total timeout budget.

The model name is caller-supplied rather than hard-coded. `Capabilities` probes
the local Codex executable at runtime and reports whether model and reasoning
selection are supported, the reasoning transport (for example
`config:model_reasoning_effort`), plus any model list the installed CLI can
return. A failed model probe does not block Flutter actions. Current Flutter
build/test actions preserve these fields as request context and explicitly
return `modelApplied: false` and `reasoningApplied: false`; they do not launch a
model or claim that model settings changed the Flutter process.

## Result and exit codes

Every CLI JSON response and MCP `structuredContent` uses the same envelope:
`contractVersion`, `requestId`, `action`, `ok`, `exitCode`, `category`,
`startedAt`, `durationMs`, `data`, and `error`.

| Exit | Category | Meaning |
| ---: | --- | --- |
| 0 | `success` | Action completed |
| 2 | `invalid_request` | Unknown action or invalid argument |
| 3 | `unavailable_dependency` | Required SDK/toolchain file is missing |
| 4 | `execution_failed` | Flutter returned a non-zero exit code |
| 5 | `timeout` | The action exceeded its total wall-clock budget, including test-host recovery |
| 10 | `internal` | Unexpected adapter failure |

Credential-shaped text is redacted before stdout, stderr, or error messages are
returned. The capability probe never enumerates environment variables.

## MCP registration

Register `pwsh` with arguments `-NoProfile`, `-File`, and the absolute path to
`command/Invoke-FlutterDesignMcp.ps1`. The server implements `initialize`,
`ping`, `tools/list`, and `tools/call`. It exposes `flutter_design.execute` and
`flutter_design.capabilities`. Stdio carries one JSON-RPC message per line;
protocol messages are the only stdout output.

## Regression

Run `pwsh -NoProfile -File command/Test-FlutterDesignAutomation.ps1` for the
schema, adapter, CLI, MCP, exit-code, model/reasoning, and capability contract.
Add `-Integration` for a real CLI/MCP runtime capability probe that is isolated
from in-progress application source. Add `-AppIntegration` for real CLI and MCP
execution of `test/control_catalog_test.dart`; it requires the current
application source to compile. Use the shared CLI entry with
`Analyze`, `Test`, `BuildWindowsDebug`, or `BuildAndroidRelease` for the complete
application integration gates.
