[CmdletBinding()]
param([switch]$Integration, [switch]$AppIntegration)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$OutputEncoding = [Text.UTF8Encoding]::new($false)
$projectRoot = Split-Path -Parent $PSScriptRoot
$cli = Join-Path $PSScriptRoot 'Invoke-FlutterClient.ps1'
$mcp = Join-Path $PSScriptRoot 'Invoke-FlutterDesignMcp.ps1'
$schemaPath = Join-Path $PSScriptRoot 'flutter-design-contract.json'
$passed = 0
function Assert-True([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw "ASSERTION FAILED: $Message" }
    $script:passed++
    Write-Host "PASS: $Message"
}
function Invoke-McpLines([string[]]$Messages) {
    @(($Messages -join [Environment]::NewLine) | & pwsh -NoProfile -File $mcp -ProjectRoot $projectRoot | ForEach-Object { $_ | ConvertFrom-Json -Depth 32 })
}
$module = Import-Module (Join-Path $PSScriptRoot 'FlutterDesign.Automation.psm1') -Force -PassThru
$schema = Get-Content -LiteralPath $schemaPath -Raw | ConvertFrom-Json -Depth 32
Assert-True ($schema.contractVersion -eq '1.1.0') 'contract schema version'
Assert-True (@($schema.properties.action.enum).Count -eq 12) 'contract action catalog'
Assert-True ($null -ne $schema.'$defs'.executionData -and $null -ne $schema.'$defs'.capabilitiesData -and $null -ne $schema.'$defs'.componentsData) 'contract publishes action result data schemas'
$hostFailureSample = @('00:01 +1: D:/vibecoding/project/flutter-design/test/control_catalog_test.dart: control catalog passes', 'Failed to load "D:/vibecoding/project/flutter-design/test/app_shell_lifecycle_test.dart": Connection closed before test suite loaded.') -join [Environment]::NewLine
$isolatedRetryPaths = @(& $module { param($Output, $Root) Get-FailedFlutterTestPaths -Output $Output -ProjectRoot $Root } $hostFailureSample $projectRoot)
Assert-True ($isolatedRetryPaths.Count -eq 1 -and $isolatedRetryPaths[0] -eq 'test/app_shell_lifecycle_test.dart') 'test-host recovery selects only affected test files'
$expiredBudget = $false
try { & $module { Get-RemainingTimeoutSeconds -Deadline ([datetime]::UtcNow.AddSeconds(-1)) } | Out-Null } catch [System.TimeoutException] { $expiredBudget = $true }
Assert-True $expiredBudget 'test-host recovery shares the action timeout budget'

$cliJson = & pwsh -NoProfile -File $cli -Action Analyze -DryRun -Output Json -RequestId cli-contract -Model dynamic-model -Reasoning high
Assert-True ($LASTEXITCODE -eq 0) 'CLI success exit code'
$cliResult = $cliJson | ConvertFrom-Json -Depth 32
Assert-True ($cliResult.ok -and $cliResult.requestId -eq 'cli-contract') 'CLI result envelope'
Assert-True ($cliResult.data.arguments[0] -eq 'analyze') 'CLI action adapter'
$selectedTestJson = & pwsh -NoProfile -File $cli -Action Test -TestPath test/control_catalog_test.dart -DryRun -Output Json -RequestId cli-selected-test
Assert-True ($LASTEXITCODE -eq 0) 'CLI selected test dry-run exit code'
$selectedTest = $selectedTestJson | ConvertFrom-Json -Depth 32
Assert-True ($selectedTest.data.arguments -contains 'test/control_catalog_test.dart') 'CLI selected test path reaches shared action command'
Assert-True ($cliResult.data.model -eq 'dynamic-model' -and $cliResult.data.reasoning -eq 'high') 'CLI preserves model and reasoning metadata'
Assert-True (-not $cliResult.data.modelApplied -and -not $cliResult.data.reasoningApplied) 'build actions identify model metadata as non-applied'

$fastStartFixture = Join-Path $projectRoot '.tmp\faststart-contract-fixture'
try {
    if (Test-Path -LiteralPath $fastStartFixture) { Remove-Item -LiteralPath $fastStartFixture -Recurse -Force }
    New-Item -ItemType Directory -Force -Path (Join-Path $fastStartFixture 'web'), (Join-Path $fastStartFixture 'lib'), (Join-Path $fastStartFixture 'assets') | Out-Null
    Set-Content -LiteralPath (Join-Path $fastStartFixture 'pubspec.yaml') -Encoding utf8 -Value @(
        'name: faststart_contract_fixture',
        'environment:',
        '  sdk: ^3.12.0',
        'dependencies:',
        '  flutter:',
        '    sdk: flutter',
        'flutter:',
        '  uses-material-design: true'
    )
    Set-Content -LiteralPath (Join-Path $fastStartFixture 'web\index.html') -Encoding utf8 -Value '<!doctype html><html><head><base href="$FLUTTER_BASE_HREF"></head><body><script>{{flutter_bootstrap_js}}</script></body></html>'
    Set-Content -LiteralPath (Join-Path $fastStartFixture 'assets\logo.png') -Encoding utf8 -Value 'fixture'
    Set-Content -LiteralPath (Join-Path $fastStartFixture 'lib\main.dart') -Encoding utf8 -Value @(
        "import 'package:flutter/widgets.dart';",
        'Future<void> main() async {',
        '  WidgetsFlutterBinding.ensureInitialized();',
        '  await Future<void>.delayed(Duration.zero);',
        '  runApp(const SizedBox());',
        '}'
    )

    $fastDryJson = & pwsh -NoProfile -File $cli -Action OptimizeWebFastStart -TargetProjectRoot $fastStartFixture -CriticalAsset assets/logo.png -DryRun -Output Json -RequestId faststart-dry
    Assert-True ($LASTEXITCODE -eq 0) 'FastStart dry-run exit code'
    $fastDry = $fastDryJson | ConvertFrom-Json -Depth 32
    $fastDryReport = $fastDry.data.stdout | ConvertFrom-Json -Depth 32
    Assert-True ($fastDry.ok -and $fastDryReport.changedFiles.Count -eq 2) 'FastStart dry-run reports bootstrap and index changes'
    Assert-True ($fastDryReport.criticalAssets[0] -eq 'assets/assets/logo.png') 'FastStart maps a project Flutter asset to its deployed Web asset URL'
    Assert-True ($fastDryReport.mainStartup.blockingAwaits.Count -eq 1) 'FastStart reports pre-runApp await'

    $fastMulti = Invoke-FlutterDesignAction -Action OptimizeWebFastStart -Arguments @{ targetProjectRoot = $fastStartFixture; criticalAsset = @('assets/logo.png', 'assets/splash.webp') } -ProjectRoot $projectRoot -RequestId faststart-multi -TimeoutSeconds 120 -DryRun

    $fastMultiReport = $fastMulti.data.stdout | ConvertFrom-Json -Depth 32
    Assert-True ($fastMulti.ok -and $fastMultiReport.criticalAssets.Count -eq 2) 'FastStart preserves multiple critical assets across automation transport'

    $fastMcpRequest = [ordered]@{
        jsonrpc = '2.0'
        id = 'mcp-faststart'
        method = 'tools/call'
        params = [ordered]@{
            name = 'flutter_design.execute'
            arguments = [ordered]@{
                action = 'OptimizeWebFastStart'
                arguments = [ordered]@{
                    targetProjectRoot = $fastStartFixture
                    criticalAsset = @('assets/logo.png', 'assets/splash.webp')
                }
                requestId = 'mcp-faststart'
                dryRun = $true
            }
        }
    } | ConvertTo-Json -Depth 12 -Compress
    $fastMcpResponse = Invoke-McpLines @($fastMcpRequest)
    Assert-True ($LASTEXITCODE -eq 0) 'FastStart MCP process exit code'
    $fastMcpResult = $fastMcpResponse[0].result.structuredContent
    $fastMcpReport = $fastMcpResult.data.stdout | ConvertFrom-Json -Depth 32
    Assert-True ($fastMcpResult.ok -and $fastMcpReport.criticalAssets.Count -eq 2) 'FastStart MCP preserves multiple critical assets'

    $fastApplyJson = & pwsh -NoProfile -File $cli -Action OptimizeWebFastStart -TargetProjectRoot $fastStartFixture -CriticalAsset assets/logo.png -Output Json -RequestId faststart-apply

    Assert-True ($LASTEXITCODE -eq 0) 'FastStart apply exit code'
    $fastApply = $fastApplyJson | ConvertFrom-Json -Depth 32
    $fastApplyReport = $fastApply.data.stdout | ConvertFrom-Json -Depth 32
    Assert-True ($fastApplyReport.changedFiles.Count -eq 2) 'FastStart first apply mutates exactly managed web files'
    Assert-True ((Get-Content -LiteralPath (Join-Path $fastStartFixture 'web\flutter_bootstrap.js') -Raw) -match 'onEntrypointLoaded') 'FastStart writes modern Flutter loader hook'

    $fastSecondJson = & pwsh -NoProfile -File $cli -Action OptimizeWebFastStart -TargetProjectRoot $fastStartFixture -CriticalAsset assets/logo.png -Output Json -RequestId faststart-second
    Assert-True ($LASTEXITCODE -eq 0) 'FastStart second apply exit code'
    $fastSecond = $fastSecondJson | ConvertFrom-Json -Depth 32
    $fastSecondReport = $fastSecond.data.stdout | ConvertFrom-Json -Depth 32
    Assert-True ($fastSecondReport.changedFiles.Count -eq 0) 'FastStart is idempotent'
} finally {
    if (Test-Path -LiteralPath $fastStartFixture) { Remove-Item -LiteralPath $fastStartFixture -Recurse -Force }
}

$invalidJson = & pwsh -NoProfile -File $cli -Action DoesNotExist -DryRun -Output Json -RequestId cli-invalid

Assert-True ($LASTEXITCODE -eq 2) 'CLI invalid action exit code'
$invalid = $invalidJson | ConvertFrom-Json -Depth 32
Assert-True ($invalid.category -eq 'invalid_request' -and $invalid.error.code -eq 'unknown_action') 'CLI action error classification'

$invalidReasoningJson = & pwsh -NoProfile -File $cli -Action Analyze -DryRun -Output Json -RequestId cli-reasoning -Reasoning impossible
Assert-True ($LASTEXITCODE -eq 2) 'CLI invalid reasoning exit code'
$invalidReasoning = $invalidReasoningJson | ConvertFrom-Json -Depth 32
Assert-True ($invalidReasoning.error.code -eq 'invalid_reasoning') 'CLI invalid reasoning is a contract error'

$invalidTimeoutJson = & pwsh -NoProfile -File $cli -Action Analyze -DryRun -Output Json -RequestId cli-timeout -TimeoutSeconds not-a-number
Assert-True ($LASTEXITCODE -eq 2) 'CLI invalid timeout exit code'
$invalidTimeout = $invalidTimeoutJson | ConvertFrom-Json -Depth 32
Assert-True ($invalidTimeout.error.code -eq 'invalid_timeout') 'CLI invalid timeout is a contract error'

$messages = @(
    '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"contract-test","version":"1"}}}',
    '{"jsonrpc":"2.0","method":"notifications/initialized"}',
    '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}',
    '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"flutter_design.execute","arguments":{"action":"Analyze","requestId":"mcp-contract","model":"dynamic-model","reasoning":"high","dryRun":true}}}',
    '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"flutter_design.execute","arguments":{"action":"Analyze","requestId":"mcp-invalid","reasoning":"impossible","dryRun":true}}}',
    '{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"flutter_design.upstreams","arguments":{}}}'
)
$responses = Invoke-McpLines $messages
Assert-True ($LASTEXITCODE -eq 0) 'MCP stdio process exit code'
Assert-True ($responses.Count -eq 5) 'MCP notification produces no response'
Assert-True ($responses[0].result.serverInfo.name -eq 'flutter-design' -and $responses[0].result.protocolVersion -eq '2025-06-18') 'MCP initialize and protocol negotiation'
$mcpToolNames = @($responses[1].result.tools | ForEach-Object { [string]$_.name })
$mcpBaseTools = @('flutter_design.execute', 'flutter_design.capabilities', 'flutter_design.upstreams', 'flutter_design.refresh', 'flutter_design.sync_upstreams')
Assert-True (@($mcpBaseTools | Where-Object { $mcpToolNames -notcontains $_ }).Count -eq 0) 'MCP tools/list publishes every FlutterDesign tool'
$mcpAggregationGaps = @()
foreach ($upstream in @($responses[4].result.structuredContent.upstreams | Where-Object { $_.available })) {
    if (@($mcpToolNames | Where-Object { $_ -like "flutter_design.$([string]$upstream.prefix).*" }).Count -eq 0) { $mcpAggregationGaps += [string]$upstream.id }
}
Assert-True (@($responses[4].result.structuredContent.upstreams).Count -ge 1 -and $mcpAggregationGaps.Count -eq 0) 'MCP tools/list aggregates every available upstream'
$mcpResult = $responses[2].result.structuredContent
Assert-True ($mcpResult.ok -and $mcpResult.requestId -eq 'mcp-contract') 'MCP result envelope'
Assert-True ($mcpResult.data.arguments[0] -eq $cliResult.data.arguments[0]) 'CLI and MCP share action resolution'
Assert-True ($mcpResult.data.model -eq 'dynamic-model' -and $mcpResult.data.reasoning -eq 'high') 'MCP preserves model and reasoning metadata'
Assert-True ($responses[3].result.isError -and $responses[3].result.structuredContent.error.code -eq 'invalid_reasoning') 'MCP invalid reasoning is a tool contract error'

$parseError = Invoke-McpLines @('{bad json')
Assert-True ($parseError[0].error.code -eq -32700) 'MCP malformed JSON is the only parse error path'

$capabilityJson = & pwsh -NoProfile -File $cli -Action Capabilities -Output Json -RequestId capabilities
Assert-True ($LASTEXITCODE -eq 0) 'capabilities probe exit code'
$capabilities = $capabilityJson | ConvertFrom-Json -Depth 32
Assert-True ($capabilities.data.transports -contains 'cli-json' -and $capabilities.data.transports -contains 'mcp-stdio') 'capabilities report both transports'
Assert-True ($null -ne $capabilities.data.runtime.model.available) 'model capability is dynamically probed'
if ($capabilities.data.runtime.model.reasoningSelection) {
    Assert-True (-not [string]::IsNullOrWhiteSpace($capabilities.data.runtime.model.reasoningTransport)) 'reasoning capability reports its runtime transport'
}

$componentJson = & pwsh -NoProfile -File $cli -Action Components -Output Json -RequestId components
Assert-True ($LASTEXITCODE -eq 0) 'components listing exit code'
$components = $componentJson | ConvertFrom-Json -Depth 32
Assert-True (-not [string]::IsNullOrWhiteSpace([string]$components.data.version)) 'components listing reports the index version'
Assert-True (@($components.data.components).Count -gt 20) 'components listing returns the app-owned catalog'
Assert-True (@($components.data.replacedStandardControls) -contains 'AlertDialog') 'components listing reports the hidden standard controls'

$componentMcp = Invoke-McpLines @('{"jsonrpc":"2.0","id":"mcp-components","method":"tools/call","params":{"name":"flutter_design.execute","arguments":{"action":"Components","requestId":"mcp-components"}}}')
Assert-True ($LASTEXITCODE -eq 0) 'MCP components listing exit code'
Assert-True ($componentMcp[0].result.structuredContent.ok -and @($componentMcp[0].result.structuredContent.data.replacedStandardControls) -contains 'AlertDialog') 'MCP components listing matches the CLI'

if ($Integration) {
    $mcpCapabilities = Invoke-McpLines @('{"jsonrpc":"2.0","id":"integration-mcp-capabilities","method":"tools/call","params":{"name":"flutter_design.capabilities","arguments":{}}}')
    Assert-True ($LASTEXITCODE -eq 0) 'integration MCP capabilities process exit code'
    Assert-True ($mcpCapabilities[0].result.structuredContent.ok) 'integration MCP capabilities result'
    Assert-True (-not [string]::IsNullOrWhiteSpace($mcpCapabilities[0].result.structuredContent.data.runtime.flutter.version)) 'integration MCP probes the real Flutter runtime'
}
if ($AppIntegration) {
    $testJson = & pwsh -NoProfile -File $cli -Action Test -TestPath test/control_catalog_test.dart -Output Json -RequestId app-integration-cli-test -TimeoutSeconds 600
    Assert-True ($LASTEXITCODE -eq 0) 'app integration CLI component test exit code'
    $componentTest = $testJson | ConvertFrom-Json -Depth 32
    Assert-True ($componentTest.ok -and $componentTest.data.stdout -match 'All tests passed') 'app integration CLI component test output'

    $mcpTest = Invoke-McpLines @('{"jsonrpc":"2.0","id":"app-integration-mcp-test","method":"tools/call","params":{"name":"flutter_design.execute","arguments":{"action":"Test","arguments":{"testPath":["test/control_catalog_test.dart"]},"requestId":"app-integration-mcp-test","timeoutSeconds":600}}}')
    Assert-True ($LASTEXITCODE -eq 0) 'app integration MCP process exit code'
    Assert-True ($mcpTest[0].result.structuredContent.ok -and $mcpTest[0].result.structuredContent.data.stdout -match 'All tests passed') 'app integration MCP component test output'
    Assert-True ($mcpTest[0].result.structuredContent.data.arguments -contains 'test/control_catalog_test.dart') 'app integration CLI and MCP use the same selected test argument'
}

Write-Host "AutomationContractTests: $passed passed; Integration=$Integration; AppIntegration=$AppIntegration"
