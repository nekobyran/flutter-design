[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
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
$schema = Get-Content -LiteralPath $schemaPath -Raw | ConvertFrom-Json -Depth 32
Assert-True ($schema.contractVersion -eq '1.0.0') 'contract schema version'
Assert-True (@($schema.properties.action.enum).Count -eq 10) 'contract action catalog'
$cliJson = & pwsh -NoProfile -File $cli -Action Analyze -DryRun -Output Json -RequestId cli-contract
Assert-True ($LASTEXITCODE -eq 0) 'CLI success exit code'
$cliResult = $cliJson | ConvertFrom-Json -Depth 32
Assert-True ($cliResult.ok -and $cliResult.requestId -eq 'cli-contract') 'CLI result envelope'
Assert-True ($cliResult.data.arguments[0] -eq 'analyze') 'CLI action adapter'
$invalidJson = & pwsh -NoProfile -File $cli -Action DoesNotExist -DryRun -Output Json -RequestId cli-invalid
Assert-True ($LASTEXITCODE -eq 2) 'CLI invalid request exit code'
$invalid = $invalidJson | ConvertFrom-Json -Depth 32
Assert-True ($invalid.category -eq 'invalid_request' -and $invalid.error.code -eq 'unknown_action') 'CLI error classification'
$messages = @(
    '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"contract-test","version":"1"}}}',
    '{"jsonrpc":"2.0","method":"notifications/initialized"}',
    '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}',
    '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"flutter_design.execute","arguments":{"action":"Analyze","requestId":"mcp-contract","model":"dynamic-model","reasoning":"high","dryRun":true}}}'
)
$mcpOutput = ($messages -join [Environment]::NewLine) | & pwsh -NoProfile -File $mcp -ProjectRoot $projectRoot
Assert-True ($LASTEXITCODE -eq 0) 'MCP stdio process exit code'
$responses = @($mcpOutput | ForEach-Object { $_ | ConvertFrom-Json -Depth 32 })
Assert-True ($responses.Count -eq 3) 'MCP notification produces no response'
Assert-True ($responses[0].result.serverInfo.name -eq 'flutter-design') 'MCP initialize'
Assert-True (@($responses[1].result.tools).Count -eq 2) 'MCP tools/list'
$mcpResult = $responses[2].result.structuredContent
Assert-True ($mcpResult.ok -and $mcpResult.requestId -eq 'mcp-contract') 'MCP result envelope'
Assert-True ($mcpResult.data.arguments[0] -eq $cliResult.data.arguments[0]) 'CLI and MCP share action resolution'
Assert-True ($mcpResult.data.model -eq 'dynamic-model' -and $mcpResult.data.reasoning -eq 'high') 'MCP preserves model and reasoning metadata'
$capabilityJson = & pwsh -NoProfile -File $cli -Action Capabilities -Output Json -RequestId capabilities
Assert-True ($LASTEXITCODE -eq 0) 'capabilities probe exit code'
$capabilities = $capabilityJson | ConvertFrom-Json -Depth 32
Assert-True ($capabilities.data.transports -contains 'cli-json' -and $capabilities.data.transports -contains 'mcp-stdio') 'capabilities report both transports'
Assert-True ($null -ne $capabilities.data.runtime.model.available) 'model capability is dynamically probed'
Write-Host "AutomationContractTests: $passed passed"
