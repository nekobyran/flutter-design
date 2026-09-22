# FlutterDesign CLI / MCP automation contract

`tool/flutter_design_domain.dart` is the single execution owner.

Supported actions include workspace resolve/format, UI/workspace/root analyze+test, independent consumer smoke, blank-template resolve/analyze/test/archive parity, Kotlin skill verification, Android Release, Windows Release, and blank-template Windows Release.

Every result contains:

```json
{
  "action": "...",
  "command": ["..."],
  "workingDirectory": "...",
  "status": "PASS|FAIL",
  "exitCode": 0,
  "stdout": "...",
  "stderr": "...",
  "artifacts": []
}
```

`tool/flutter_design_action.dart` is the JSON CLI adapter. `tool/flutter_design_mcp.dart` exposes the same action through MCP stdio JSON-RPC. `command/Invoke-FlutterClient.ps1` remains a compatibility adapter and delegates routine actions to the Dart domain runner.

Root testing first runs the aggregate suite. Only a recognized Flutter test-host failure (exit 79, `did not complete`, or `Connection closed before test suite loaded`) activates a bounded, one-pass-per-file isolation recovery within the shared timeout budget. Ordinary assertion/test failures are never retried as host failures.
