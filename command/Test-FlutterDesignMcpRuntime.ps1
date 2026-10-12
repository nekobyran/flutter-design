#requires -Version 7.0
<#
.SYNOPSIS
    Drives the FlutterDesign aggregator against a LIVE official Dart MCP upstream
    that is connected to a live Flutter debug session's DTD, and captures the
    genuine runtime resource exposed by the official server.
.DESCRIPTION
    This is not a fixture. It talks to the real `dart mcp-server` over stdio via
    command/Invoke-FlutterDesignMcp.ps1, connects the upstream `dtd` tool to a
    real `ws://127.0.0.1:.../` DTD instance started by `flutter run`, and then
    lists/reads the `runtime-errors://<vm-service-id>` resource that
    dart_mcp_server registers in lib/src/mixins/dtd.dart `_addVmService`.
#>
param(
    [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot),
    [Parameter(Mandatory = $true)][string]$DtdUri,
    [switch]$RestartRuntime,
    [string]$OutFile = (Join-Path $ProjectRoot '.tmp/mcp-runtime-evidence.json')
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$OutputEncoding = [Text.UTF8Encoding]::new($false)

$psi = [System.Diagnostics.ProcessStartInfo]::new()
$psi.FileName = 'pwsh'
foreach ($a in @('-NoProfile', '-File', (Join-Path $ProjectRoot 'command\Invoke-FlutterDesignMcp.ps1'), '-ProjectRoot', $ProjectRoot)) { $psi.ArgumentList.Add($a) }
$psi.WorkingDirectory = $ProjectRoot
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.StandardInputEncoding = [Text.UTF8Encoding]::new($false)
$psi.StandardOutputEncoding = [Text.UTF8Encoding]::new($false)
$proc = [System.Diagnostics.Process]::Start($psi)

$script:rootsRequests = 0
$script:steps = New-Object System.Collections.Generic.List[object]

function Read-ServerMessage {
    while ($true) {
        $line = $proc.StandardOutput.ReadLine()
        if ($null -eq $line) { throw "MCP server exited: $($proc.StandardError.ReadToEnd())" }
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        return ($line | ConvertFrom-Json -Depth 60)
    }
}
function Send-Mcp {
    param([hashtable]$Request)
    $proc.StandardInput.WriteLine(($Request | ConvertTo-Json -Depth 60 -Compress))
    $proc.StandardInput.Flush()
    while ($true) {
        $m = Read-ServerMessage
        $method = [string]$m.method
        if (-not [string]::IsNullOrWhiteSpace($method)) {
            if ($method -eq 'roots/list') {
                $script:rootsRequests++
                $reply = @{ jsonrpc = '2.0'; id = $m.id; result = @{ roots = @(@{ uri = ([System.Uri]$ProjectRoot).AbsoluteUri; name = 'flutter-design' }) } }
                $proc.StandardInput.WriteLine(($reply | ConvertTo-Json -Depth 60 -Compress))
                $proc.StandardInput.Flush()
                continue
            }
            continue
        }
        if ($m.id -eq $Request.id) { return $m }
    }
}
function Record {
    param([string]$Name, [object]$Value)
    $script:steps.Add([pscustomobject]@{ step = $Name; value = $Value })
    Write-Output ("MCP_RUNTIME_STEP={0}" -f $Name)
}
function DartNamespacedResources {
    param([object]$ListResult)
    return @($ListResult.result.resources | Where-Object { [string]$_.uri -like 'flutter-design+dart://*' })
}

try {
    $init = Send-Mcp @{ jsonrpc = '2.0'; id = 1; method = 'initialize'; params = @{ protocolVersion = '2025-06-18'; capabilities = @{ roots = @{ listChanged = $true } }; clientInfo = @{ name = 'live-dtd-driver'; version = '1.0.0' } } }
    Record 'initialize' @{ server = $init.result.serverInfo.name; version = $init.result.serverInfo.version; resources = $init.result.capabilities.resources }
    $proc.StandardInput.WriteLine('{"jsonrpc":"2.0","method":"notifications/initialized","params":{}}')
    $proc.StandardInput.Flush()
    $null = Send-Mcp @{ jsonrpc = '2.0'; id = 2; method = 'ping'; params = @{} }
    $tools = Send-Mcp @{ jsonrpc = '2.0'; id = 20; method = 'tools/list'; params = @{} }
    $officialTools = @($tools.result.tools | Where-Object { $_.name -like 'flutter_design.dart.*' })
    Record 'tools/list' @{ totalCount = @($tools.result.tools).Count; officialDartCount = $officialTools.Count }

    $before = Send-Mcp @{ jsonrpc = '2.0'; id = 3; method = 'resources/list'; params = @{} }
    $beforeDart = DartNamespacedResources $before
    Record 'resources/list-before-dtd-connect' @{ dartNamespacedCount = $beforeDart.Count; dartUris = @($beforeDart | ForEach-Object { $_.uri }) }

    $connect = Send-Mcp @{ jsonrpc = '2.0'; id = 4; method = 'tools/call'; params = @{ name = 'flutter_design.dart.dtd'; arguments = @{ command = 'connect'; uri = $DtdUri } } }
    Record 'tools/call-dart.dtd-connect' @{ isError = $connect.result.isError; text = @($connect.result.content | ForEach-Object { $_.text }) }

    $apps = Send-Mcp @{ jsonrpc = '2.0'; id = 5; method = 'tools/call'; params = @{ name = 'flutter_design.dart.dtd'; arguments = @{ command = 'listConnectedApps' } } }
    Record 'tools/call-dart.dtd-listConnectedApps' @{ isError = $apps.result.isError; text = @($apps.result.content | ForEach-Object { $_.text }); structured = $apps.result.structuredContent }
    if ($RestartRuntime) {
        $restart = Send-Mcp @{ jsonrpc = '2.0'; id = 21; method = 'tools/call'; params = @{ name = 'flutter_design.dart.hot_restart'; arguments = @{} } }
        Record 'tools/call-dart.hot_restart' @{ isError = $restart.result.isError }
        if ($restart.result.isError -or $restart.error) { throw 'Official Dart hot restart failed for the selected runtime.' }
    }

    $after = Send-Mcp @{ jsonrpc = '2.0'; id = 6; method = 'resources/list'; params = @{} }
    $afterDart = DartNamespacedResources $after
    Record 'resources/list-after-dtd-connect' @{ dartNamespacedCount = $afterDart.Count; dartResources = @($afterDart) }

    $templates = Send-Mcp @{ jsonrpc = '2.0'; id = 7; method = 'resources/templates/list'; params = @{} }
    $dartTemplates = @($templates.result.resourceTemplates | Where-Object { [string]$_.uriTemplate -like 'flutter-design+dart://*' })
    Record 'resources/templates/list' @{ dartNamespacedTemplateCount = $dartTemplates.Count }

    $read = $null
    $readAttempts = 0
    if ($afterDart.Count -gt 0) {
        $resourceUri = [string]$afterDart[0].uri
        $deadline = [datetime]::UtcNow.AddSeconds(10)
        do {
            $readAttempts++
            $read = Send-Mcp @{ jsonrpc = '2.0'; id = (100 + $readAttempts); method = 'resources/read'; params = @{ uri = $resourceUri } }
            if ($read.error -or @($read.result.contents).Count -gt 0) { break }
            Start-Sleep -Milliseconds 200
        } while ([datetime]::UtcNow -lt $deadline)
        Record 'resources/read-runtime-errors' @{ requestedUri = $resourceUri; result = $read.result; error = $read.error }
    }

    $upstreams = Send-Mcp @{ jsonrpc = '2.0'; id = 9; method = 'tools/call'; params = @{ name = 'flutter_design.upstreams'; arguments = @{} } }
    $dartStatus = @($upstreams.result.structuredContent.upstreams | Where-Object { $_.id -eq 'dart' })[0]
    Record 'flutter_design.upstreams' @{ dart = $dartStatus }

    $summary = [pscustomobject]@{
        ok = ($afterDart.Count -gt 0 -and $null -ne $read -and $null -eq $read.error -and @($read.result.contents).Count -gt 0 -and @($read.result.contents)[0].uri -eq $resourceUri)
        transport = 'official-dart-via-aggregator-stdio'
        totalToolCount = @($tools.result.tools).Count
        officialDartToolCount = $officialTools.Count
        dartNamespacedResourcesBeforeConnect = $beforeDart.Count
        dartNamespacedResourcesAfterConnect = $afterDart.Count
        runtimeResourceUri = if ($afterDart.Count -gt 0) { [string]$afterDart[0].uri } else { $null }
        runtimeResourceName = if ($afterDart.Count -gt 0) { [string]$afterDart[0].name } else { $null }
        runtimeResourceDescription = if ($afterDart.Count -gt 0) { [string]$afterDart[0].description } else { $null }
        readContentCount = if ($null -ne $read) { @($read.result.contents).Count } else { 0 }
        readAttempts = $readAttempts
        readContentChars = if ($null -ne $read) { @($read.result.contents | ForEach-Object { $_.text.Length }) } else { @() }
        rootsRequests = $script:rootsRequests
        steps = @($script:steps | ForEach-Object { $_.step })
    }
    $summary | ConvertTo-Json -Depth 60 | Set-Content -LiteralPath $OutFile -Encoding utf8
    Write-Output ('SUMMARY ' + ($summary | ConvertTo-Json -Depth 60 -Compress))
    if (-not $summary.ok) { throw 'Official Dart runtime resource list/read did not complete successfully.' }
} finally {
    if (-not $proc.HasExited) { $proc.Kill($true) }
    $proc.Dispose()
}
