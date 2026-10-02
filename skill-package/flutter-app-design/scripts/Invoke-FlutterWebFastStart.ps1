#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$ProjectRoot,
        [string[]]$CriticalAsset = @(),
    [string]$CriticalAssetJson,
    [switch]$Benchmark,
    [switch]$DryRun,
    [ValidateSet('Text', 'Json')][string]$Output = 'Text',
    [ValidateRange(60, 86400)][int]$TimeoutSeconds = 1800
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

$FastStartMarker = 'flutter-design-faststart:bootstrap-v1'
$ShellBegin = '<!-- flutter-design-faststart:begin -->'
$ShellEnd = '<!-- flutter-design-faststart:end -->'

function Resolve-FlutterExecutable {
    $command = Get-Command flutter -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }

    foreach ($candidate in @(
        $env:FLUTTER_ROOT,
        'D:\vibecoding\sdk\flutter',
        'H:\vibecoding\sdk\flutter'
    )) {
        if ([string]::IsNullOrWhiteSpace($candidate)) { continue }
        $executable = Join-Path $candidate 'bin\flutter.bat'
        if (Test-Path -LiteralPath $executable -PathType Leaf) { return $executable }
    }

    return $null
}

function Write-Utf8Text {
    param([string]$Path, [string]$Content)
    [IO.File]::WriteAllText($Path, $Content, [Text.UTF8Encoding]::new($false))
}

function Get-Newline {
    param([string]$Text)
    if ($Text.Contains("`r`n")) { return "`r`n" }
    return "`n"
}

function ConvertTo-JavaScriptJson {
    param([string[]]$Values)
    return (@($Values) | ConvertTo-Json -Compress)
}

function Resolve-CriticalAssetUrls {
    param(
        [string]$Root,
        [string[]]$Values
    )

    $resolved = [System.Collections.Generic.List[string]]::new()
    foreach ($value in $Values) {
        if ([string]::IsNullOrWhiteSpace($value)) { continue }
        $asset = $value.Trim().Replace('\', '/')

        if ($asset -match '^(?:[A-Za-z][A-Za-z0-9+.-]*:|//|/)') {
            $resolved.Add($asset)
            continue
        }

        if ($asset.StartsWith('web/')) {
            $webSource = Join-Path $Root $asset
            if (Test-Path -LiteralPath $webSource -PathType Leaf) {
                $resolved.Add($asset.Substring(4))
                continue
            }
        }

        $webRelativeSource = Join-Path (Join-Path $Root 'web') $asset
        if (Test-Path -LiteralPath $webRelativeSource -PathType Leaf) {
            $resolved.Add($asset)
            continue
        }

        $flutterAssetSource = Join-Path $Root $asset
        if (Test-Path -LiteralPath $flutterAssetSource -PathType Leaf) {
            $resolved.Add("assets/$asset")
            continue
        }

        $resolved.Add($asset)
    }

    return @($resolved | Select-Object -Unique)
}

function New-BootstrapContent {

    param([string[]]$Assets)
    $assetJson = ConvertTo-JavaScriptJson -Values $Assets
    $template = @'
"use strict";
// flutter-design-faststart:bootstrap-v1
{{flutter_js}}
{{flutter_build_config}}

const flutterDesignFastStart = (() => {
  const startedAt = performance.now();
  const marks = Object.create(null);
  const criticalAssets = __CRITICAL_ASSETS__;

  function mark(name) {
    marks[name] = performance.now() - startedAt;
    performance.mark(`flutter-design-faststart:${name}`);
  }

  async function preloadCriticalAssets() {
    if (criticalAssets.length === 0) {
      mark("criticalAssetsReady");
      return;
    }

    await Promise.allSettled(
      criticalAssets.map((asset) =>
        fetch(new URL(asset, document.baseURI), { cache: "force-cache" }),
      ),
    );
    mark("criticalAssetsReady");
  }

  function finishShell() {
    const shell = document.querySelector("#flutter-faststart-shell");
    if (shell) {
      shell.setAttribute("data-ready", "true");
      shell.remove();
    }
  }

  function report() {
    const snapshot = {
      bootstrapMs: marks.bootstrap ?? 0,
      entrypointMs: marks.entrypointLoaded ?? null,
      engineMs: marks.engineInitialized ?? null,
      criticalAssetsMs: marks.criticalAssetsReady ?? null,
      runAppMs: marks.runAppResolved ?? null,
      postRunAppPaintMs: marks.postRunAppPaint ?? null,
    };
    window.__flutterDesignFastStartMetrics = snapshot;
    console.info("[FlutterWebFastStart]", snapshot);
  }

  return { mark, preloadCriticalAssets, finishShell, report, marks };
})();

window.__flutterDesignFastStart = flutterDesignFastStart;
flutterDesignFastStart.mark("bootstrap");

_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    flutterDesignFastStart.mark("entrypointLoaded");

    const engineFuture = engineInitializer.initializeEngine().then((appRunner) => {
      flutterDesignFastStart.mark("engineInitialized");
      return appRunner;
    });

    const preloadFuture = flutterDesignFastStart.preloadCriticalAssets();
    const [appRunner] = await Promise.all([engineFuture, preloadFuture]);

    await appRunner.runApp();
    flutterDesignFastStart.mark("runAppResolved");

    requestAnimationFrame(() => {
      requestAnimationFrame(() => {
        flutterDesignFastStart.mark("postRunAppPaint");
        flutterDesignFastStart.finishShell();
        flutterDesignFastStart.report();
      });
    });
  },
});
'@
    return $template.Replace('__CRITICAL_ASSETS__', $assetJson)
}

function New-ShellBlock {
    param([string]$Newline)
    $block = @'
<!-- flutter-design-faststart:begin -->
<style id="flutter-design-faststart-style">
  #flutter-faststart-shell {
    position: fixed;
    inset: 0;
    z-index: 2147483647;
    display: grid;
    place-items: center;
    background: Canvas;
    color: CanvasText;
    font: 500 14px/1.4 system-ui, -apple-system, "Segoe UI", sans-serif;
  }
  #flutter-faststart-shell .flutter-faststart-indicator {
    width: 28px;
    height: 28px;
    border: 3px solid color-mix(in srgb, CanvasText 18%, transparent);
    border-top-color: CanvasText;
    border-radius: 50%;
    animation: flutter-faststart-spin .8s linear infinite;
  }
  @keyframes flutter-faststart-spin { to { transform: rotate(360deg); } }
  @media (prefers-reduced-motion: reduce) {
    #flutter-faststart-shell .flutter-faststart-indicator { animation: none; }
  }
</style>
<div id="flutter-faststart-shell" role="status" aria-live="polite" aria-label="Loading application">
  <div class="flutter-faststart-indicator" aria-hidden="true"></div>
</div>
<!-- flutter-design-faststart:end -->
'@
        return (($block -replace "`r?`n", $Newline).TrimEnd([char[]]"`r`n"))
}

function Update-IndexHtml {
    param([string]$Current)
    $nl = Get-Newline -Text $Current
    $shell = New-ShellBlock -Newline $nl
    $updated = $Current

    $managedPattern = '(?s)<!-- flutter-design-faststart:begin -->.*?<!-- flutter-design-faststart:end -->'
    if ([regex]::IsMatch($updated, $managedPattern)) {
        $updated = [regex]::Replace($updated, $managedPattern, [Text.RegularExpressions.MatchEvaluator]{ param($m) $shell }, 1)
    } else {
        $body = [regex]::Match($updated, '(?i)<body\b[^>]*>')
        if (-not $body.Success) { throw 'web/index.html does not contain a <body> element.' }
        $insertAt = $body.Index + $body.Length
        $updated = $updated.Insert($insertAt, $nl + $shell)
    }

    $inlineBootstrapPattern = '(?is)<script\b[^>]*>\s*\{\{flutter_bootstrap_js\}\}\s*</script>'
    $updated = [regex]::Replace($updated, $inlineBootstrapPattern, '')

    $legacyLoaderPattern = '(?is)<script\b(?![^>]*\bsrc=)[^>]*>.*?window\.addEventListener\s*\(\s*[''"]load[''"].*?_flutter\.loader\..*?</script>'
    $updated = [regex]::Replace($updated, $legacyLoaderPattern, '')

    $legacyFlutterScriptPattern = '(?is)<script\b[^>]*\bsrc\s*=\s*[''"][^''"]*flutter\.js[''"][^>]*>\s*</script>'
    $updated = [regex]::Replace($updated, $legacyFlutterScriptPattern, '')

    $bootstrapScriptPattern = '(?is)<script\b[^>]*\bsrc\s*=\s*[''"][^''"]*flutter_bootstrap\.js[''"][^>]*>\s*</script>'
    $updated = [regex]::Replace($updated, $bootstrapScriptPattern, '')

        $updated = $updated.Replace('{{flutter_bootstrap_js}}', '')
    $updated = [regex]::Replace($updated, '(?s)[\t ]*(?:\r?\n)+[\t ]*(?=</body\s*>)', '')

        $bootstrapTag = '<script src="flutter_bootstrap.js" async></script>'
    $bodyClose = [regex]::Match($updated, '(?i)</body\s*>')
    if (-not $bodyClose.Success) { throw 'web/index.html does not contain a </body> element.' }
    $beforeBody = $updated.Substring(0, $bodyClose.Index).TrimEnd()
    $afterBody = $updated.Substring($bodyClose.Index)
    $updated = $beforeBody + $nl + '  ' + $bootstrapTag + $nl + $afterBody

    return $updated

}

function Get-MainAwaitReport {
    param([string]$Root)
    $mainPath = Join-Path $Root 'lib\main.dart'
    if (-not (Test-Path -LiteralPath $mainPath -PathType Leaf)) {
        return [pscustomobject]@{
            mainFile = 'lib/main.dart'
            found = $false
            runAppLine = $null
            blockingAwaits = @()
            scan = 'heuristic'
        }
    }

    $lines = [IO.File]::ReadAllLines($mainPath)
    $mainLine = -1
    $runAppLine = -1

    for ($i = 0; $i -lt $lines.Length; $i++) {
        if ($mainLine -lt 0 -and $lines[$i] -match '\bmain\s*\(') { $mainLine = $i }
        if ($mainLine -ge 0 -and $lines[$i] -match '\brunApp\s*\(') {
            $runAppLine = $i
            break
        }
    }

    $awaits = [System.Collections.Generic.List[object]]::new()
    if ($mainLine -ge 0 -and $runAppLine -gt $mainLine) {
        for ($i = $mainLine; $i -lt $runAppLine; $i++) {
            $trimmed = $lines[$i].Trim()
            if ($trimmed.StartsWith('//')) { continue }
            if ($lines[$i] -match '\bawait\b') {
                $awaits.Add([pscustomobject]@{
                    line = $i + 1
                    code = $trimmed
                })
            }
        }
    }

    return [pscustomobject]@{
        mainFile = 'lib/main.dart'
        found = $true
        runAppLine = if ($runAppLine -ge 0) { $runAppLine + 1 } else { $null }
        blockingAwaits = @($awaits)
        scan = 'heuristic'
    }
}

function Get-BuildPayload {
    param([string]$Root)
    $buildRoot = Join-Path $Root 'build\web'
                if (-not (Test-Path -LiteralPath $buildRoot -PathType Container)) {
        return [pscustomobject]@{ totalBytes = 0; startupBytes = 0; startupFiles = @(); engineCandidateBytes = 0; engineCandidateFiles = @() }
    }

    $files = @(Get-ChildItem -LiteralPath $buildRoot -Recurse -File)
    $startup = @($files | Where-Object {
        $relative = [IO.Path]::GetRelativePath($buildRoot, $_.FullName).Replace('\', '/')
        $relative -match '^(flutter_bootstrap\.js|flutter\.js|main\.dart\.(js|mjs|wasm))$'
    })
    $engineCandidates = @($files | Where-Object {
        $relative = [IO.Path]::GetRelativePath($buildRoot, $_.FullName).Replace('\', '/')
        $relative -match '^canvaskit/.+\.(js|wasm)$' -and $relative -notmatch '\.symbols$'
    })

    return [pscustomobject]@{
        totalBytes = [long](($files | Measure-Object -Property Length -Sum).Sum)
        startupBytes = [long](($startup | Measure-Object -Property Length -Sum).Sum)
        startupFiles = @($startup | ForEach-Object {
            [pscustomobject]@{
                path = [IO.Path]::GetRelativePath($buildRoot, $_.FullName).Replace('\', '/')
                bytes = [long]$_.Length
            }
        })
        engineCandidateBytes = [long](($engineCandidates | Measure-Object -Property Length -Sum).Sum)
        engineCandidateFiles = @($engineCandidates | ForEach-Object {
            [pscustomobject]@{
                path = [IO.Path]::GetRelativePath($buildRoot, $_.FullName).Replace('\', '/')
                bytes = [long]$_.Length
            }
        })
    }
}

function Invoke-Benchmark {
    param(
        [string]$Root,
        [string]$Flutter,
        [int]$BudgetSeconds
    )

    if ([string]::IsNullOrWhiteSpace($Flutter)) {
        throw 'Flutter executable was not found; benchmark requires Flutter on PATH or under D:/vibecoding/sdk/flutter or H:/vibecoding/sdk/flutter.'
    }

    $helpOutput = (& $Flutter build web --help 2>&1 | Out-String)
    if ($LASTEXITCODE -ne 0) { throw 'Could not inspect flutter build web capabilities.' }

    $common = @('build', 'web', '--release')
    if ($helpOutput -match '--no-web-resources-cdn') { $common += '--no-web-resources-cdn' }

            $variants = [System.Collections.Generic.List[object]]::new()
    $variants.Add([pscustomobject]@{ name = 'dart2js'; args = @($common) })
            if ($helpOutput -match '(?m)^\s*--wasm\s') {
        $variants.Add([pscustomobject]@{ name = 'wasm'; args = @($common + '--wasm') })
        if ($helpOutput -match '--enable-wasm-deferred-loading') {
            $variants.Add([pscustomobject]@{ name = 'wasm-deferred'; args = @($common + '--wasm' + '--enable-wasm-deferred-loading') })
        }
    }

    $started = [datetime]::UtcNow
    $results = [System.Collections.Generic.List[object]]::new()

    foreach ($variant in $variants) {
        $elapsed = ([datetime]::UtcNow - $started).TotalSeconds
        if ($elapsed -ge $BudgetSeconds) {
            $results.Add([pscustomobject]@{
                variant = $variant.name
                ok = $false
                skipped = $true
                durationMs = 0
                totalBytes = 0
                startupBytes = 0
                startupFiles = @()
                engineCandidateBytes = 0
                engineCandidateFiles = @()
                message = 'benchmark timeout budget exhausted before this variant'
            })
            continue
        }

        $stopwatch = [Diagnostics.Stopwatch]::StartNew()
        Push-Location $Root
        try {
            $outputText = (& $Flutter @($variant.args) 2>&1 | Out-String)
            $exitCode = $LASTEXITCODE
        } finally {
            Pop-Location
            $stopwatch.Stop()
        }
        $payload = if ($exitCode -eq 0) { Get-BuildPayload -Root $Root } else { [pscustomobject]@{ totalBytes = 0; startupBytes = 0; startupFiles = @(); engineCandidateBytes = 0; engineCandidateFiles = @() } }
        $results.Add([pscustomobject]@{
            variant = $variant.name
            ok = ($exitCode -eq 0)
            skipped = $false
            durationMs = [int]$stopwatch.ElapsedMilliseconds
            totalBytes = [long]$payload.totalBytes
            startupBytes = [long]$payload.startupBytes
            startupFiles = @($payload.startupFiles)
            engineCandidateBytes = [long]$payload.engineCandidateBytes
            engineCandidateFiles = @($payload.engineCandidateFiles)
            message = if ($exitCode -eq 0) { 'build completed' } else { ($outputText.Trim() | Select-Object -First 1) }
        })
    }

    return @($results)
}

try {
    $resolvedRoot = (Resolve-Path -LiteralPath $ProjectRoot).Path
    $pubspec = Join-Path $resolvedRoot 'pubspec.yaml'
    $indexPath = Join-Path $resolvedRoot 'web\index.html'
    $bootstrapPath = Join-Path $resolvedRoot 'web\flutter_bootstrap.js'

    if (-not (Test-Path -LiteralPath $pubspec -PathType Leaf)) { throw "Not a Flutter project: pubspec.yaml is missing under $resolvedRoot" }
    if (-not (Test-Path -LiteralPath $indexPath -PathType Leaf)) { throw "Flutter Web is not initialized: web/index.html is missing under $resolvedRoot" }

            $criticalAssetValues = [System.Collections.Generic.List[string]]::new()
    foreach ($asset in $CriticalAsset) {
        if (-not [string]::IsNullOrWhiteSpace($asset)) { $criticalAssetValues.Add([string]$asset) }
    }
    if (-not [string]::IsNullOrWhiteSpace($CriticalAssetJson)) {
        $decodedAssets = @($CriticalAssetJson | ConvertFrom-Json)
        foreach ($asset in $decodedAssets) {
            if (-not [string]::IsNullOrWhiteSpace([string]$asset)) { $criticalAssetValues.Add([string]$asset) }
        }
    }
        $normalizedAssets = @(Resolve-CriticalAssetUrls -Root $resolvedRoot -Values @($criticalAssetValues))

    $bootstrap = New-BootstrapContent -Assets $normalizedAssets

    $index = [IO.File]::ReadAllText($indexPath)
    $newIndex = Update-IndexHtml -Current $index

    $changed = [System.Collections.Generic.List[string]]::new()
    if ($index -cne $newIndex) { $changed.Add('web/index.html') }

    $existingBootstrap = if (Test-Path -LiteralPath $bootstrapPath -PathType Leaf) { [IO.File]::ReadAllText($bootstrapPath) } else { $null }
    if ($null -ne $existingBootstrap -and $existingBootstrap -notmatch [regex]::Escape($FastStartMarker)) {
        throw 'web/flutter_bootstrap.js already contains a custom bootstrap. FastStart will not overwrite unknown custom loader logic.'
    }
    if ($existingBootstrap -cne $bootstrap) { $changed.Add('web/flutter_bootstrap.js') }

    if (-not $DryRun) {
        if ($index -cne $newIndex) { Write-Utf8Text -Path $indexPath -Content $newIndex }
        if ($existingBootstrap -cne $bootstrap) { Write-Utf8Text -Path $bootstrapPath -Content $bootstrap }
    }

    $mainReport = Get-MainAwaitReport -Root $resolvedRoot
    $flutter = Resolve-FlutterExecutable
    $benchmarkResults = @()
    if ($Benchmark -and -not $DryRun) {
        $benchmarkResults = @(Invoke-Benchmark -Root $resolvedRoot -Flutter $flutter -BudgetSeconds $TimeoutSeconds)
    }

    $report = [pscustomobject][ordered]@{
        schemaVersion = 1
        projectRoot = $resolvedRoot
        dryRun = [bool]$DryRun
        applied = (-not $DryRun)
        changedFiles = @($changed)
        criticalAssets = @($normalizedAssets)
        bootstrap = [pscustomobject]@{
            strategy = 'onEntrypointLoaded + initializeEngine/preload Promise.all'
            waitsForWindowLoad = $false
            shell = 'web/index.html#flutter-faststart-shell'
            metricsGlobal = '__flutterDesignFastStartMetrics'
            paintMetric = 'postRunAppPaintMs (double requestAnimationFrame after runApp; approximate, not Flutter engine first-frame telemetry)'
        }
        mainStartup = $mainReport
        benchmarkRequested = [bool]$Benchmark
        benchmark = @($benchmarkResults)
        flutterExecutable = $flutter
    }

    if ($Output -eq 'Json') {
        $report | ConvertTo-Json -Depth 12 -Compress
    } else {
        Write-Output "Flutter Web FastStart: $resolvedRoot"
        Write-Output "Applied: $(-not $DryRun); changed: $(@($changed) -join ', ')"
        Write-Output "Critical assets: $($normalizedAssets.Count)"
        Write-Output "Pre-runApp awaits: $(@($mainReport.blockingAwaits).Count)"
        foreach ($item in @($mainReport.blockingAwaits)) {
            Write-Output "  line $($item.line): $($item.code)"
        }
        if ($Benchmark) {
            foreach ($item in $benchmarkResults) {
                                Write-Output "Benchmark $($item.variant): ok=$($item.ok) durationMs=$($item.durationMs) startupBytes=$($item.startupBytes) engineCandidateBytes=$($item.engineCandidateBytes) totalBytes=$($item.totalBytes)"
            }
        }
    }
    exit 0
} catch {
    $failure = [pscustomobject][ordered]@{
        schemaVersion = 1
        ok = $false
        error = $_.Exception.Message
    }
    if ($Output -eq 'Json') {
        $failure | ConvertTo-Json -Compress
    } else {
        [Console]::Error.WriteLine("Flutter Web FastStart failed: $($_.Exception.Message)")
    }
    exit 1
}
