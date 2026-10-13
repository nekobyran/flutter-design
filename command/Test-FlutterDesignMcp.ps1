#requires -Version 7.0
<#
.SYNOPSIS
    Protocol-level fixture test for the unified FlutterDesign MCP server.
.DESCRIPTION
    Drives the real stdio server (tool/flutter_design_mcp_server.dart through
    command/Invoke-FlutterDesignMcp.ps1) and proves, on the wire protocol:
      * initialize negotiates the Tools and Resources capabilities;
      * consumer roots are requested from the client and reported back, never
        the library's own root;
      * tools/list publishes every owned tool plus the available upstream tools;
      * resources/list publishes local resources and namespaced upstream ones;
      * resources/read serves local resources plus upstream passthrough with URI
        reverse mapping, and two upstreams exposing the same URI stay distinct;
      * an upstream that exits mid-flight settles its pending request and keeps
        a sanitized error instead of stalling to the request timeout;
      * a missing upstream executable fails fast without stalling the server.

    By default every upstream command is replaced by a local PowerShell fixture
    so the run is deterministic and never starts the Flutter/Dart SDK. Pass
    -RealUpstreams to keep the official Dart MCP upstream and assert it serves
    tools and resources.
#>
[CmdletBinding()]
param(
    [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot),
    [switch]$RealUpstreams,
    [int]$StallBudgetSeconds = 15
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$OutputEncoding = [Text.UTF8Encoding]::new($false)

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw "FlutterDesign MCP protocol test failed: $Message" }
}

$fixtureRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("flutterdesign-mcp-protocol-" + [guid]::NewGuid().ToString('n'))
New-Item -ItemType Directory -Path $fixtureRoot -Force | Out-Null
$restoreEnv = @{}
$process = $null

function New-FixtureCommand {
    param([string]$Name, [string]$Mode, [string]$Tag)
    $cmdPath = Join-Path $fixtureRoot "$Name.cmd"
    $body = "@echo off`r`npwsh -NoProfile -ExecutionPolicy Bypass -File `"%~dp0fixture.ps1`" -Mode $Mode -Tag $Tag`r`n"
    Set-Content -LiteralPath $cmdPath -Value $body -Encoding ascii
    return $cmdPath
}

try {
    $fixtureScript = @'
param(
    [string]$Mode = 'ok',
    [string]$Tag = 'fixture',
    [Parameter(ValueFromRemainingArguments = $true)]$Rest
)
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$sharedUri = 'fixture://fixture/shared'
$templateUri = 'fixture://package/{path}'
$lastRootsReceived = $null
$rootBurstReplies = 0
function Write-Line([object]$Object) {
    [Console]::Out.WriteLine(($Object | ConvertTo-Json -Depth 24 -Compress))
    [Console]::Out.Flush()
}
while ($true) {
    $line = [Console]::In.ReadLine()
    if ($null -eq $line) { break }
    if ([string]::IsNullOrWhiteSpace($line)) { continue }
    $message = $line | ConvertFrom-Json -Depth 24
    $method = [string]$message.method
    if ([string]::IsNullOrWhiteSpace($method)) {
        if ($message.id -eq 'upstream-roots-req-99') {
            $lastRootsReceived = $message.result.roots
        }
        continue
    }
    switch ($method) {
        'initialize' {
            Write-Line @{ jsonrpc = '2.0'; id = $message.id; result = @{ protocolVersion = '2025-06-18'; capabilities = @{ tools = @{}; resources = @{} }; serverInfo = @{ name = "fixture-$Tag"; version = '1.0.0' } } }
        }
        'tools/list' {
            if ($Tag -eq 'toolkit') {
                for ($burst = 0; $burst -lt 64; $burst++) {
                    Write-Line @{ jsonrpc = '2.0'; id = "upstream-roots-burst-$burst"; method = 'roots/list'; params = @{} }
                }
                Write-Line @{ jsonrpc = '2.0'; id = 'upstream-roots-req-99'; method = 'roots/list'; params = @{} }
                while ($true) {
                    $rootsResp = [Console]::In.ReadLine()
                    if ($null -eq $rootsResp) { break }
                    $parsed = $rootsResp | ConvertFrom-Json -Depth 16
                    if ([string]$parsed.id -like 'upstream-roots-burst-*') { $rootBurstReplies++ }
                    if ($parsed.id -eq 'upstream-roots-req-99') {
                        $lastRootsReceived = $parsed.result.roots
                        break
                    }
                }
            }
            Write-Line @{ jsonrpc = '2.0'; id = $message.id; result = @{ tools = @(@{ name = "${Tag}_echo"; title = "Fixture $Tag tool"; description = 'Fixture upstream tool'; inputSchema = @{ type = 'object'; properties = @{}; additionalProperties = $false } }) } }
        }
        'resources/list' {
            if ($Mode -eq 'exit') {
                [Console]::Error.WriteLine('Database error {"apiKey": "fixture_secret_xyz789", "token": "tok_live_12345"} connecting to https://admin:db_secret_pass999@sql.internal:5432/db')
                [Console]::Error.Flush()
                [Console]::Out.Flush()
                exit 3
            }
            Write-Line @{ jsonrpc = '2.0'; id = $message.id; result = @{ resources = @(@{ uri = $sharedUri; name = 'fixture-shared'; mimeType = 'application/json' }) } }
        }
        'resources/templates/list' {
            Write-Line @{ jsonrpc = '2.0'; id = $message.id; result = @{ resourceTemplates = @(@{ uriTemplate = $templateUri; name = "fixture-$Tag-template"; mimeType = 'application/json' }) } }
        }
        'resources/read' {
            $requested = [string]$message.params.uri
            $payload = @{ tag = $Tag; requestedUri = $requested } | ConvertTo-Json -Depth 8 -Compress
            Write-Line @{ jsonrpc = '2.0'; id = $message.id; result = @{ contents = @(@{ uri = $requested; mimeType = 'application/json'; text = $payload }) } }
        }
        'tools/call' {
            $text = if ($Tag -eq 'toolkit' -and $null -ne $lastRootsReceived) {
                ($lastRootsReceived | ConvertTo-Json -Depth 8 -Compress)
            } else {
                $Tag
            }
            Write-Line @{ jsonrpc = '2.0'; id = $message.id; result = @{ content = @(@{ type = 'text'; text = $text }); structuredContent = @{ rootsBurstReplies = $rootBurstReplies }; isError = $false } }
        }
    }
}
'@
    Set-Content -LiteralPath (Join-Path $fixtureRoot 'fixture.ps1') -Value $fixtureScript -Encoding utf8
    $okMaestro = New-FixtureCommand -Name 'fixture-maestro' -Mode 'ok' -Tag 'maestro'
    $okToolkit = New-FixtureCommand -Name 'fixture-toolkit' -Mode 'ok' -Tag 'toolkit'
    $okDart = New-FixtureCommand -Name 'fixture-dart' -Mode 'ok' -Tag 'dart'
    $exitMarionette = New-FixtureCommand -Name 'fixture-exit' -Mode 'exit' -Tag 'marionette'
    $missingDevtools = Join-Path $fixtureRoot 'missing-devtools-server.exe'

    $overrides = [ordered]@{
        'FLUTTER_DESIGN_MCP_MAESTRO_COMMAND' = $okMaestro
        'FLUTTER_DESIGN_MCP_TOOLKIT_COMMAND' = $okToolkit
        'FLUTTER_DESIGN_MCP_MARIONETTE_COMMAND' = $exitMarionette
        'FLUTTER_DESIGN_MCP_DEVTOOLS_COMMAND' = $missingDevtools
    }
    if (-not $RealUpstreams) { $overrides['FLUTTER_DESIGN_MCP_DART_COMMAND'] = $okDart }
    foreach ($name in $overrides.Keys) {
        $restoreEnv[$name] = [Environment]::GetEnvironmentVariable($name)
        [Environment]::SetEnvironmentVariable($name, $overrides[$name])
    }

    $consumerRootPath = [System.IO.Path]::GetFullPath((Join-Path $fixtureRoot 'consumer-demo'))
    $consumerRootUri = ([System.Uri]$consumerRootPath).AbsoluteUri

    $psi = [System.Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = 'pwsh'
    foreach ($arg in @('-NoProfile', '-File', (Join-Path $PSScriptRoot 'Invoke-FlutterDesignMcp.ps1'), '-ProjectRoot', $ProjectRoot)) {
        $psi.ArgumentList.Add($arg)
    }
    $psi.WorkingDirectory = $ProjectRoot
    $psi.UseShellExecute = $false
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardInputEncoding = [Text.UTF8Encoding]::new($false)
    $psi.StandardOutputEncoding = [Text.UTF8Encoding]::new($false)
    $process = [System.Diagnostics.Process]::Start($psi)

    $script:RootsRequests = 0
    function Read-ServerMessage {
        while ($true) {
            $line = $process.StandardOutput.ReadLine()
            if ($null -eq $line) { throw "MCP server exited: $($process.StandardError.ReadToEnd())" }
            if ([string]::IsNullOrWhiteSpace($line)) { continue }
            return ($line | ConvertFrom-Json -Depth 40)
        }
    }
    function Send-Mcp {
        param([hashtable]$Request)
        $process.StandardInput.WriteLine(($Request | ConvertTo-Json -Depth 40 -Compress))
        $process.StandardInput.Flush()
        while ($true) {
            $message = Read-ServerMessage
            $method = [string]$message.method
            if (-not [string]::IsNullOrWhiteSpace($method)) {
                if ($method -eq 'roots/list') {
                    $script:RootsRequests++
                    $reply = @{
                        jsonrpc = '2.0'
                        id = $message.id
                        result = @{ roots = @(
                            @{ uri = $consumerRootUri; name = 'consumer-demo' },
                            @{ uri = $consumerRootPath; name = 'consumer-demo-plain-path' }
                        ) }
                    }
                    $process.StandardInput.WriteLine(($reply | ConvertTo-Json -Depth 40 -Compress))
                    $process.StandardInput.Flush()
                    continue
                }
                continue
            }
            return $message
        }
    }

    $init = Send-Mcp @{ jsonrpc = '2.0'; id = 1; method = 'initialize'; params = @{ protocolVersion = '2025-06-18'; capabilities = @{ roots = @{ listChanged = $true } }; clientInfo = @{ name = 'flutter-design-protocol-test'; version = '1.0.0' } } }
    Assert-True ($init.result.serverInfo.name -eq 'flutter-design' -and $init.result.protocolVersion -eq '2025-06-18') 'initialize negotiates the flutter-design server'
    Assert-True ($null -ne $init.result.capabilities.tools) 'initialize declares the tools capability'
    Assert-True ($null -ne $init.result.capabilities.resources) 'initialize declares the resources capability'

    # Roots fetch must be initiated ONLY after notifications/initialized
    Assert-True ($script:RootsRequests -eq 0) 'server does NOT request roots before notifications/initialized'

    # Send notifications/initialized
    $process.StandardInput.WriteLine('{"jsonrpc":"2.0","method":"notifications/initialized","params":{}}')
    $process.StandardInput.Flush()

    # Ping gives server event loop a turn to dispatch roots/list and receive our response
    $null = Send-Mcp @{ jsonrpc = '2.0'; id = 2; method = 'ping'; params = @{} }
    Assert-True ($script:RootsRequests -ge 1) 'server requests roots from the client after notifications/initialized'

    # Nonstandard inbound server roots/list alias has been removed (spec: roots/list is server-to-client only)
    $rootsInbound = Send-Mcp @{ jsonrpc = '2.0'; id = 3; method = 'roots/list'; params = @{} }
    Assert-True ($rootsInbound.error.code -eq -32601) 'nonstandard inbound roots/list alias returns method not found (-32601)'

    $tools = Send-Mcp @{ jsonrpc = '2.0'; id = 4; method = 'tools/list'; params = @{} }
    $toolNames = @($tools.result.tools | ForEach-Object { [string]$_.name })
    $ownedTools = @(
        'flutter_design.execute', 'flutter_design.capabilities', 'flutter_design.upstreams', 'flutter_design.refresh',
        'flutter_design.sync_upstreams', 'flutter_design.components', 'flutter_design.reference_links', 'flutter_design.doctor'
    )
    Assert-True (@($ownedTools | Where-Object { $toolNames -notcontains $_ }).Count -eq 0) 'tools/list publishes every owned tool'

    # Verify bidirectional stdio: toolkit upstream asked server for roots and received consumer root
    $toolkitEcho = Send-Mcp @{ jsonrpc = '2.0'; id = 5; method = 'tools/call'; params = @{ name = 'flutter_design.fmt.toolkit_echo'; arguments = @{} } }
    $toolkitText = [string]$toolkitEcho.result.content[0].text
    Assert-True ($toolkitText -match [regex]::Escape($consumerRootUri)) 'upstream received consumer file-URI roots over bidirectional stdio with preserved id'
    Assert-True ($toolkitEcho.result.structuredContent.rootsBurstReplies -eq 64) '64 interleaved upstream roots requests complete without locking the write sink'

    $components = Send-Mcp @{ jsonrpc = '2.0'; id = 6; method = 'tools/call'; params = @{ name = 'flutter_design.components'; arguments = @{} } }
    $componentData = $components.result.structuredContent
    Assert-True (-not [string]::IsNullOrWhiteSpace([string]$componentData.version)) 'flutter_design.components reports the index version'
    Assert-True (@($componentData.components).Count -ge 40) 'flutter_design.components returns the app-owned catalog'
    Assert-True (@($componentData.replacedStandardControls) -contains 'AlertDialog') 'flutter_design.components reports replaced standard controls'
    $queryTool = @($tools.result.tools | Where-Object { $_.name -eq 'flutter_design.components' })[0]
    Assert-True ($queryTool.description.Contains('Batch Chinese/English names')) 'tools/list exposes the basic skill text'
    Assert-True ($queryTool.inputSchema.properties.names.type -eq 'array') 'component query accepts a batch'
    $batch = Send-Mcp @{ jsonrpc = '2.0'; id = 61; method = 'tools/call'; params = @{ name = 'flutter_design.components'; arguments = @{ names = @('组合动效', 'AppResponsiveGrid', '无缝卡片') } } }
    $batchData = $batch.result.structuredContent
    Assert-True ($batchData.mode -eq 'query' -and @($batchData.components).Count -eq 3) 'Chinese and English component batch returns all requested records'
    Assert-True (@($batchData.components[0].requirements).Count -gt 0 -and $batchData.components[0].publicImport -eq 'package:flutter_design/flutter_design.dart') 'component query returns usage requirements and public import'
    $unknown = Send-Mcp @{ jsonrpc = '2.0'; id = 62; method = 'tools/call'; params = @{ name = 'flutter_design.components'; arguments = @{ names = @('UnknownComponent') } } }
    Assert-True ($unknown.result.isError -and $unknown.result.structuredContent.error.Contains('UnknownComponent')) 'unknown component reports a named error'

    $references = Send-Mcp @{ jsonrpc = '2.0'; id = 7; method = 'tools/call'; params = @{ name = 'flutter_design.reference_links'; arguments = @{} } }
    $links = @($references.result.structuredContent.links)
    Assert-True ($links.Count -ge 8 -and $links -contains 'https://github.com/dart-lang/ai') 'flutter_design.reference_links returns the upstream repositories'

    $stallWatch = [System.Diagnostics.Stopwatch]::StartNew()
    $resources = Send-Mcp @{ jsonrpc = '2.0'; id = 8; method = 'resources/list'; params = @{} }
    $stallWatch.Stop()
    $resourceList = @($resources.result.resources)
    $resourceUris = @($resourceList | ForEach-Object { [string]$_.uri })
    $localUris = @(
        'flutter-design://components', 'flutter-design://selection-policy', 'flutter-design://reference-links',
        'flutter-design://skill', 'flutter-design://skill/controls-navigation', 'flutter-design://skill/pages-layout',
        'flutter-design://skill/architecture-theme', 'flutter-design://mcp/upstreams'
    )
    Assert-True (@($localUris | Where-Object { $resourceUris -notcontains $_ }).Count -eq 0) 'resources/list publishes every local resource'
    Assert-True ($stallWatch.Elapsed.TotalSeconds -lt $StallBudgetSeconds) "resources/list with a missing upstream did not stall (took $([math]::Round($stallWatch.Elapsed.TotalSeconds, 2))s)"

    # Collision test: same upstream original URI 'fixture://fixture/shared' stays distinct under maestro and toolkit (fmt) namespaces
    $sharedOriginal = 'fixture://fixture/shared'
    $maestroResource = @($resourceList | Where-Object { [string]$_.name -like 'maestro:*' })
    $toolkitResource = @($resourceList | Where-Object { [string]$_.name -like 'fmt:*' })
    Assert-True ($maestroResource.Count -eq 1 -and $toolkitResource.Count -eq 1) 'resources/list aggregates namespaced upstream resources'
    $maestroUri = [string]$maestroResource[0].uri
    $toolkitUri = [string]$toolkitResource[0].uri
    Assert-True ($maestroUri.StartsWith('flutter-design+maestro://')) 'maestro resources use the flutter-design+maestro namespace'
    Assert-True ($toolkitUri.StartsWith('flutter-design+fmt://')) 'toolkit resources use the flutter-design+fmt namespace'
    Assert-True ($maestroUri -ne $toolkitUri) 'the same upstream resource URI stays distinct per upstream (collision prevented)'
    $maestroOriginal = [System.Uri]::UnescapeDataString($maestroUri.Substring('flutter-design+maestro://'.Length))
    $toolkitOriginal = [System.Uri]::UnescapeDataString($toolkitUri.Substring('flutter-design+fmt://'.Length))
    Assert-True ($maestroOriginal -eq $sharedOriginal -and $toolkitOriginal -eq $sharedOriginal) 'namespaced URIs reverse-map to the upstream original URI'

    # Test resource templates list and RFC6570 placeholder preservation
    $templates = Send-Mcp @{ jsonrpc = '2.0'; id = 9; method = 'resources/templates/list'; params = @{} }
    $templateList = @($templates.result.resourceTemplates)
    $templateUris = @($templateList | ForEach-Object { [string]$_.uriTemplate })
    Assert-True (@($templateUris | Where-Object { $_ -like '*skill/{section}' }).Count -ge 1) 'local skill template is listed'
    $toolkitTemplate = @($templateList | Where-Object { [string]$_.name -like 'fmt:*' })
    Assert-True ($toolkitTemplate.Count -eq 1) 'upstream resource template is listed'
    $toolkitTemplateUri = [string]$toolkitTemplate[0].uriTemplate
    Assert-True ($toolkitTemplateUri.Contains('{path}')) 'RFC6570 template placeholder {path} is preserved in namespaced template URI'

    # Test URI template instantiation roundtrip
    $instantiatedUri = $toolkitTemplateUri.Replace('{path}', [System.Uri]::EscapeDataString('lib/main.dart'))
    $readTemplate = Send-Mcp @{ jsonrpc = '2.0'; id = 10; method = 'resources/read'; params = @{ uri = $instantiatedUri } }
    $readTemplatePayload = ([string]$readTemplate.result.contents[0].text) | ConvertFrom-Json -Depth 16
    Assert-True ($readTemplatePayload.requestedUri -eq 'fixture://package/lib/main.dart') 'instantiated template URI roundtrips to upstream original URI'
    Assert-True ($readTemplate.result.contents[0].uri -eq $instantiatedUri) 'template read content keeps the public resource namespace'

    # Read local and upstream resources
    $componentsResource = Send-Mcp @{ jsonrpc = '2.0'; id = 11; method = 'resources/read'; params = @{ uri = 'flutter-design://components' } }
    $componentsText = [string]$componentsResource.result.contents[0].text
    $componentsJson = $componentsText | ConvertFrom-Json -Depth 32
    Assert-True ($componentsJson.version -eq $componentData.version -and @($componentsJson.components).Count -eq @($componentData.components).Count) 'flutter-design://components matches the direct tool'

    $policyResource = Send-Mcp @{ jsonrpc = '2.0'; id = 12; method = 'resources/read'; params = @{ uri = 'flutter-design://selection-policy' } }
    $policyJson = ([string]$policyResource.result.contents[0].text) | ConvertFrom-Json -Depth 32
    Assert-True (@($policyJson.hide_replaced_material_controls) -contains 'AlertDialog') 'flutter-design://selection-policy serves the selection policy'

    $skillResource = Send-Mcp @{ jsonrpc = '2.0'; id = 13; method = 'resources/read'; params = @{ uri = 'flutter-design://skill/controls-navigation' } }
    $skillText = [string]$skillResource.result.contents[0].text
    Assert-True ($skillText -match 'flutter_design\.components' -and $skillText -notmatch '\bAppAdaptiveNavigationBar\b') 'skill partition delegates component usage to queries'

    $maestroRead = Send-Mcp @{ jsonrpc = '2.0'; id = 14; method = 'resources/read'; params = @{ uri = $maestroUri } }
    $maestroPayload = ([string]$maestroRead.result.contents[0].text) | ConvertFrom-Json -Depth 16
    Assert-True ($maestroPayload.tag -eq 'maestro') 'resources/read passes a namespaced request through to the maestro upstream'
    Assert-True ($maestroPayload.requestedUri -eq $sharedOriginal) 'the upstream received the reverse-mapped original URI'
    Assert-True ($maestroRead.result.contents[0].uri -eq $maestroUri) 'maestro read content retains its public namespace'

    $toolkitRead = Send-Mcp @{ jsonrpc = '2.0'; id = 15; method = 'resources/read'; params = @{ uri = $toolkitUri } }
    $toolkitPayload = ([string]$toolkitRead.result.contents[0].text) | ConvertFrom-Json -Depth 16
    Assert-True ($toolkitPayload.tag -eq 'toolkit' -and $toolkitPayload.requestedUri -eq $sharedOriginal) 'the second namespace reads the same original URI from its own upstream'
    Assert-True ($toolkitRead.result.contents[0].uri -eq $toolkitUri) 'toolkit read content stays distinct from maestro content'

    $unknown = Send-Mcp @{ jsonrpc = '2.0'; id = 16; method = 'resources/read'; params = @{ uri = 'flutter-design://does-not-exist' } }
    Assert-True ($unknown.error.code -eq -32602) 'resources/read rejects an unknown local resource'
    $unavailableRead = Send-Mcp @{ jsonrpc = '2.0'; id = 22; method = 'resources/read'; params = @{ uri = 'flutter-design+devtools://fixture%3A%2F%2Ffixture%2Fshared' } }
    Assert-True ($unavailableRead.error.code -eq -32000) 'an unavailable resource upstream returns a JSON-RPC resource error'
    Assert-True ($null -eq $unavailableRead.result) 'resource failures never return a tools/call-shaped result'

    $upstreamStatus = Send-Mcp @{ jsonrpc = '2.0'; id = 17; method = 'tools/call'; params = @{ name = 'flutter_design.upstreams'; arguments = @{} } }
    $upstreams = @($upstreamStatus.result.structuredContent.upstreams)
    $availableUpstreams = @($upstreams | Where-Object { $_.available })
    Assert-True ($availableUpstreams.Count -ge 1) 'at least one upstream is available through the fixture'
    $aggregationGaps = @()
    foreach ($upstream in $availableUpstreams) {
        if (@($toolNames | Where-Object { $_ -like "flutter_design.$([string]$upstream.prefix).*" }).Count -eq 0) {
            $aggregationGaps += [string]$upstream.id
        }
    }
    Assert-True ($aggregationGaps.Count -eq 0) "tools/list aggregates every available upstream (gaps: $($aggregationGaps -join ', '))"

    $doctor = Send-Mcp @{ jsonrpc = '2.0'; id = 18; method = 'tools/call'; params = @{ name = 'flutter_design.doctor'; arguments = @{} } }
    $doctorData = $doctor.result.structuredContent
    Assert-True ($doctorData.ok -eq $true) 'flutter_design.doctor reports ok'
    Assert-True ([int]$doctorData.counts.ownedTools -eq $ownedTools.Count) 'flutter_design.doctor counts every owned tool'

    # Roots verification: only valid file: URI is accepted; plain path was rejected; library root is never reported
    Assert-True ([int]$doctorData.roots.consumerRootCount -eq 1) 'doctor reports exactly 1 consumer root (plain path was rejected)'
    $docRoots = @($doctorData.roots.roots | ForEach-Object { [string]$_.uri })
    Assert-True ($docRoots -contains $consumerRootUri) 'doctor reports the valid file-URI consumer root'
    Assert-True (-not ($docRoots -contains $consumerRootPath)) 'doctor proves plain paths are rejected without compatibility fallback'
    $libraryRootUri = ([System.Uri][System.IO.Path]::GetFullPath($ProjectRoot)).AbsoluteUri
    Assert-True (-not ($docRoots -contains $libraryRootUri)) 'doctor never reports library root'

    # Doctor SDK check: actual Flutter SDK, not MCP install folder
    Assert-True ($doctorData.flutterSdk.flutterRoot -notlike '*flutterdesign-mcp*') 'doctor reports actual Flutter SDK, not MCP install folder'
    Assert-True ($doctorData.flutterSdk.flutterPresent -eq $true) 'doctor confirms Flutter SDK presence'
    Assert-True ($doctorData.flutterSdk.dartExecutablePresent -eq $true) 'doctor confirms Dart executable presence'
    Assert-True ($doctorData.mcpInstallFolder -like '*flutterdesign-mcp*') 'doctor distinguishes MCP install folder'

    # Dead upstream check: marionette exited with code 3, settled pending request, and sanitized secret credentials
    $marionette = @($doctorData.upstreams | Where-Object { $_.id -eq 'marionette' })[0]
    Assert-True ([string]$marionette.lastError -match 'exited with code 3') 'an upstream that exits mid-flight keeps a sanitized exit error'
    Assert-True ($marionette.available -eq $false) 'an upstream that exits mid-flight is reported unavailable'
    $marionetteErrors = ($marionette.recentErrors -join ' ')
    Assert-True ($marionetteErrors -match '\[REDACTED\]') 'credentials in upstream error output are redacted'
    Assert-True (-not ($marionetteErrors -match 'fixture_secret_xyz789')) 'raw apiKey is never leaked in errors'
    Assert-True (-not ($marionetteErrors -match 'tok_live_12345')) 'raw token is never leaked in errors'
    Assert-True (-not ($marionetteErrors -match 'db_secret_pass999')) 'URL password is never leaked in errors'
    Assert-True (-not ($marionetteErrors -match '\$1')) 'sanitizer does not leave unexpanded literal $1 capture'

    $devtools = @($doctorData.upstreams | Where-Object { $_.id -eq 'devtools' })[0]
    Assert-True ($devtools.executablePresent -eq $false -and [string]$devtools.lastError -match 'executable not found') 'a missing upstream executable is reported without stalling'
    Assert-True (-not [string]::IsNullOrWhiteSpace([string]$devtools.repair)) 'flutter_design.doctor offers a repair suggestion for a missing upstream'
    Assert-True ($RealUpstreams -eq $false -or [int](@($doctorData.upstreams | Where-Object { $_.id -eq 'dart' })[0].toolCount) -ge 1) 'the official Dart upstream serves tools over the real protocol'

    [pscustomobject]@{
        ok = $true
        serverVersion = [string]$init.result.serverInfo.version
        ownedToolCount = $ownedTools.Count
        aggregatedToolCount = @($toolNames | Where-Object { $_.StartsWith('flutter_design.') -and $ownedTools -notcontains $_ }).Count
        localResourceCount = $localUris.Count
        upstreamResourceCount = @($resourceUris | Where-Object { $_.StartsWith('flutter-design+') }).Count
        consumerRootCount = $docRoots.Count
        rootsRequests = $script:RootsRequests
        resourcesListSeconds = [math]::Round($stallWatch.Elapsed.TotalSeconds, 2)
        realUpstreams = [bool]$RealUpstreams
        upstreams = @($doctorData.upstreams | ForEach-Object { [pscustomobject]@{ id = $_.id; available = $_.available; executablePresent = $_.executablePresent; toolCount = $_.toolCount; resourceCount = $_.resourceCount; lastError = $_.lastError } })
    } | ConvertTo-Json -Depth 8 -Compress
} finally {
    if ($null -ne $process) {
        if (-not $process.HasExited) { $process.Kill($true) }
        $process.Dispose()
    }
    foreach ($name in $restoreEnv.Keys) {
        [Environment]::SetEnvironmentVariable($name, $restoreEnv[$name])
    }
    if (Test-Path -LiteralPath $fixtureRoot) { Remove-Item -LiteralPath $fixtureRoot -Recurse -Force }
}
