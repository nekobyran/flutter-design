#requires -Version 7.0
[CmdletBinding()]
param([string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
$psi = [System.Diagnostics.ProcessStartInfo]::new()
$psi.FileName = 'pwsh'
foreach ($arg in @('-NoProfile','-File',(Join-Path $PSScriptRoot 'Invoke-FlutterDesignMcp.ps1'),'-ProjectRoot',$ProjectRoot)) { $psi.ArgumentList.Add($arg) }
$psi.WorkingDirectory = $ProjectRoot
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$p = [System.Diagnostics.Process]::Start($psi)
function Send-Mcp([hashtable]$request) {
    $p.StandardInput.WriteLine(($request | ConvertTo-Json -Depth 32 -Compress)); $p.StandardInput.Flush()
    while ($true) {
        $line = $p.StandardOutput.ReadLine()
        if ($null -eq $line) { throw "MCP exited: $($p.StandardError.ReadToEnd())" }
        if ($line.Trim()) { return $line | ConvertFrom-Json -Depth 32 }
    }
}
try {
    $init = Send-Mcp @{jsonrpc='2.0';id=1;method='initialize';params=@{protocolVersion='2025-06-18';capabilities=@{};clientInfo=@{name='flutter-design-self-test';version='1.0.0'}}}
    $p.StandardInput.WriteLine('{"jsonrpc":"2.0","method":"notifications/initialized","params":{}}'); $p.StandardInput.Flush()
    $tools = Send-Mcp @{jsonrpc='2.0';id=2;method='tools/list';params=@{}}
    $names = @($tools.result.tools | ForEach-Object name)
    foreach ($name in @('flutter_design.execute','flutter_design.capabilities','flutter_design.upstreams','flutter_design.refresh','flutter_design.sync_upstreams')) {
        if ($name -notin $names) { throw "Missing MCP tool: $name" }
    }
    $status = Send-Mcp @{jsonrpc='2.0';id=3;method='tools/call';params=@{name='flutter_design.upstreams';arguments=@{}}}
        if ($status.result.isError) { throw 'flutter_design.upstreams failed.' }
    $capabilities = Send-Mcp @{jsonrpc='2.0';id=4;method='tools/call';params=@{name='flutter_design.capabilities';arguments=@{}}}
    if ($capabilities.result.isError) { throw 'flutter_design.capabilities failed.' }
    $referenceLinks = @($capabilities.result.structuredContent.data.referenceLinks)
    if ($referenceLinks.Count -lt 8 -or 'https://github.com/dart-lang/ai' -notin $referenceLinks) { throw 'FlutterDesign reference links are missing from code output.' }
        [pscustomobject]@{
        ok = $true
        serverVersion = $init.result.serverInfo.version
        toolCount = @($tools.result.tools).Count
        aggregatedToolCount = @($names | Where-Object { $_ -match '^flutter_design\.(dart|fmt|devtools|maestro|marionette)\.' }).Count
        upstreams = @($status.result.structuredContent.upstreams | ForEach-Object { [pscustomobject]@{ id=$_.id; available=$_.available; toolCount=$_.toolCount; lastError=$_.lastError } })
    } | ConvertTo-Json -Depth 8 -Compress
} finally {
    if (-not $p.HasExited) { $p.Kill($true) }
    $p.Dispose()
}
