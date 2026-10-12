#requires -Version 7.0
[CmdletBinding()]
param(
    [int]$TimeoutSeconds = 120,
    # Add the stock Windows host, resolve dependencies, run the static
    # transitive checks, and stop before compiling or launching the probe.
    [switch]$SkipBuild,
    # Stop after the fixture copy is verified: exercises the harness wiring
    # without calling the Flutter tool.
    [switch]$DryRun
)

# Proves the downstream consumer boundary: a project that only adds the
# `flutter_design` path dependency (no runner sources copied) receives the
# Windows native plugin transitively through pub and the generated plugin
# registrant, and the real plugin answers on its channels at runtime.
#
# The run never writes into the tracked fixture. The fixture files are copied to
# `build/nc-<stamp>/`, two levels below this package root so the fixture's
# `path: ../..` dependency still resolves here, and the stock Windows host is
# added to that copy. The working directory name is kept short on purpose: the
# Debug build writes CMake tlog paths underneath it and the total has to stay
# inside the 260-character limit, which `build/consumer-smoke-<stamp>` exceeded
# by one character. The evidence directory keeps its descriptive name because no
# compiler writes there. The fixture directory is fingerprinted before and after
# the run to show it stayed untouched.
#
# Run only inside a granted SDK window: the run calls `flutter create` and
# `flutter pub get`. The compile is capped to 2 cores, the probe is launched
# hidden, and only the probe process started here is stopped.

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$sdk = 'D:\vibecoding\sdk'
$flutter = Join-Path $sdk 'flutter-3.47.5/bin/flutter.bat'
$fixture = Join-Path $root 'tool/package_consumer_smoke'

if (-not (Test-Path -LiteralPath $flutter -PathType Leaf)) {
    throw "Flutter toolchain not found: $flutter"
}

# The Visual Studio build tools and Windows SDK live in a portable layout under
# the SDK root; the other native gates arm that environment through the shared
# automation module, so this gate arms the same one before it builds anything.
Import-Module (Join-Path $PSScriptRoot 'FlutterDesign.Automation.psm1') -Force
& (Get-Module FlutterDesign.Automation) {
    param($SdkRoot)
    Initialize-PortableWindowsToolchain -Context ([pscustomobject]@{ SdkRoot = $SdkRoot }) | Out-Null
} $sdk

# Cap the compile to 2 cores: this gate shares the machine with the other
# workers, and the CPU/RAM ceilings must hold.
$env:CMAKE_BUILD_PARALLEL_LEVEL = '2'
$env:PUB_CACHE = Join-Path $sdk 'flutter-pub-cache'

# The fixture copy lives in a short directory (see the note above): it is the
# only path that grows during the compile. The runtime/evidence directory holds
# the built bundle and the logs after the build, so it can stay descriptive.
$stamp = Get-Date -Format 'yyyyMMddHHmmss'
$runtime = Join-Path $root "build/native-consumer-runtime-$stamp"
$evidence = Join-Path $runtime 'evidence'
$work = Join-Path $root "build/nc-$stamp"
New-Item -ItemType Directory -Path $evidence -Force | Out-Null

Write-Output "NATIVE_CONSUMER_EVIDENCE=$evidence"
Write-Output "NATIVE_CONSUMER_WORKSPACE=$work"
Write-Output "NATIVE_CONSUMER_PUB_CACHE=$env:PUB_CACHE"

# Fixture sources, excluding the tooling directories and a stray tool log,
# identified by relative path, size and write time.
function Get-FixtureState {
    param([Parameter(Mandatory)][string]$Path)
    $prefix = $Path.Length + 1
    Get-ChildItem -LiteralPath $Path -Recurse -File -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch '\\(build|\.dart_tool)\\' -and $_.Extension -ne '.log' } |
        ForEach-Object { "$($_.FullName.Substring($prefix))|$($_.Length)|$($_.LastWriteTimeUtc.Ticks)" } |
        Sort-Object
}

$fixtureBefore = @(Get-FixtureState -Path $fixture)
$process = $null
try {
    # 1. Working copy of the tracked fixture. It has to start identical to the
    #    fixture, so the transitive claim is about the tracked consumer and not
    #    about a hand-built project.
    New-Item -ItemType Directory -Path $work -Force | Out-Null
    foreach ($item in @('pubspec.yaml', 'pubspec.lock', 'lib', 'test')) {
        $source = Join-Path $fixture $item
        if (-not (Test-Path -LiteralPath $source)) { throw "The consumer fixture is missing $item." }
        Copy-Item -LiteralPath $source -Destination $work -Recurse -Force
    }
    foreach ($file in @('pubspec.yaml', 'pubspec.lock')) {
        $original = Get-Content -LiteralPath (Join-Path $fixture $file) -Raw
        $copied = Get-Content -LiteralPath (Join-Path $work $file) -Raw
        if ($original -ne $copied) { throw "The working copy diverged from the fixture at $file." }
    }
    foreach ($dir in @('lib', 'test')) {
        $originalRoot = Join-Path $fixture $dir
        $copiedRoot = Join-Path $work $dir
        $original = @(Get-ChildItem -LiteralPath $originalRoot -Recurse -File |
            ForEach-Object { $_.FullName.Substring($originalRoot.Length + 1) } | Sort-Object)
        $copied = @(Get-ChildItem -LiteralPath $copiedRoot -Recurse -File |
            ForEach-Object { $_.FullName.Substring($copiedRoot.Length + 1) } | Sort-Object)
        if ($original.Count -ne $copied.Count -or ($original -join '|') -ne ($copied -join '|')) {
            throw "The working copy diverged from the fixture at $dir/."
        }
    }
    Write-Output 'NATIVE_CONSUMER_COPY=fixture-identical'

    # 2. The consumer declares only flutter_design, by the relative path the
    #    copy preserves.
    $workPubspec = Join-Path $work 'pubspec.yaml'
    $pubspecText = Get-Content -LiteralPath $workPubspec -Raw
    if ($pubspecText -match 'flutter_design_windows') {
        throw 'The consumer declares the plugin directly; the transitive claim is void.'
    }
    if ($pubspecText -notmatch 'flutter_design:\s*\r?\n\s*path:\s*\.\./\.\.') {
        throw 'The consumer does not depend on flutter_design by the expected relative path.'
    }

    if ($DryRun) {
        Write-Output 'NATIVE_CONSUMER_DRY_RUN=1'
        exit 0
    }

    Push-Location $work
    try {
        # 3. Official stock Windows host plus official dependency resolution.
        & $flutter create --platforms=windows --project-name flutter_design_consumer_smoke .
        if ($LASTEXITCODE -ne 0) { throw 'flutter create failed to add the stock Windows host.' }
        if ((Get-Content -LiteralPath $workPubspec -Raw) -ne $pubspecText) {
            throw 'flutter create rewrote pubspec.yaml; the consumer is not the fixture anymore.'
        }
        Write-Output 'NATIVE_CONSUMER_HOST=created-stock'

        & $flutter pub get
        if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed in the consumer.' }
    } finally {
        Pop-Location
    }

    # 4. Static transitive-plugin evidence: the consumer declares only
    #    flutter_design, yet the plugin arrives through pub and the generated
    #    registrant.
    $pluginsDepsPath = Join-Path $work '.flutter-plugins-dependencies'
    if (-not (Test-Path -LiteralPath $pluginsDepsPath -PathType Leaf)) {
        throw '.flutter-plugins-dependencies was not generated for the consumer.'
    }
    $pluginsDeps = Get-Content -LiteralPath $pluginsDepsPath -Raw | ConvertFrom-Json
    $windowsPlugins = @($pluginsDeps.plugins.windows)
    $transitive = @($windowsPlugins | Where-Object { $_.name -eq 'flutter_design_windows' })
    if ($transitive.Count -ne 1) {
        throw '.flutter-plugins-dependencies does not list flutter_design_windows transitively.'
    }
    # The resolved path has to be the real plugin directory inside the package,
    # not merely a string that happens to look like one. Normalize both sides so
    # the double separators and the trailing separator the pub resolver reports
    # do not decide the comparison, then compare case-insensitively.
    $expectedPluginDir = [System.IO.Path]::GetFullPath((Join-Path $root 'plugin/flutter_design_windows')).TrimEnd([char]92)
    $reportedPluginDir = [System.IO.Path]::GetFullPath($transitive[0].path).TrimEnd([char]92)
    if (-not [string]::Equals($reportedPluginDir, $expectedPluginDir, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "flutter_design_windows resolves outside the package plugin path: $($transitive[0].path)"
    }
    Write-Output "NATIVE_CONSUMER_TRANSITIVE_PLUGIN=$reportedPluginDir"

    $workCmake = Get-Content -LiteralPath (Join-Path $work 'windows/flutter/generated_plugins.cmake') -Raw
    if ($workCmake -notmatch 'flutter_design_windows') {
        throw 'The consumer generated_plugins.cmake does not link the plugin.'
    }
    $workRegistrant = Get-Content -LiteralPath (Join-Path $work 'windows/flutter/generated_plugin_registrant.cc') -Raw
    if ($workRegistrant -notmatch 'FlutterDesignWindowsPluginCApi') {
        throw 'The consumer generated_plugin_registrant.cc does not register the plugin.'
    }
    Write-Output 'NATIVE_CONSUMER_REGISTRATION=generated'

    # The consumer owns no native plugin source and no copied bridge: the plugin
    # arrives as a package, it is not pasted into the host.
    $bridgeTokens = @(
        'dynamic_island_message_bridge',
        'open_with_bridge',
        'windows_shell_contract',
        'window_chrome_host'
    )
    $copiedBridge = @(Get-ChildItem -LiteralPath $work -Recurse -File -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch '\\(build|\.dart_tool)\\' } |
        Where-Object { $file = $_; @($bridgeTokens | Where-Object { $file.Name -like "*$_*" }).Count -gt 0 })
    if ($copiedBridge.Count -gt 0) {
        throw "The consumer copied native bridge sources: $($copiedBridge.FullName -join ', ')"
    }
    $workRunner = Get-Content -LiteralPath (Join-Path $work 'windows/runner/flutter_window.cpp') -Raw
    foreach ($token in @('DynamicIslandMessageBridge', 'OpenWithBridge', 'SetSystemBackdropEnabled', 'windows_shell_contract')) {
        if ($workRunner -match $token) {
            throw "The consumer stock runner references $token; the plugin should own it."
        }
    }
    Write-Output 'NATIVE_CONSUMER_NO_COPIED_BRIDGE=1'

    if ($SkipBuild) {
        Write-Output 'NATIVE_CONSUMER_STATIC_ONLY=1'
        Write-Output 'NATIVE_CONSUMER_STATIC_PASS=1'
        exit 0
    }

    # 5. Build the consumer probe and launch it hidden.
    Push-Location $work
    try {
        & $flutter build windows --debug --target lib/native_consumer_probe.dart
        if ($LASTEXITCODE -ne 0) { throw 'The consumer native probe build failed.' }
        Copy-Item -Path (Join-Path $work 'build/windows/x64/runner/Debug/*') -Destination $runtime -Recurse -Force

        # The plugin DLL has to land beside the consumer executable: that is the
        # artifact a downstream app ships after adding only the path dependency.
        $pluginDll = Join-Path $runtime 'flutter_design_windows_plugin.dll'
        if (-not (Test-Path -LiteralPath $pluginDll -PathType Leaf)) {
            throw 'The consumer bundle does not carry flutter_design_windows_plugin.dll.'
        }
        Write-Output 'NATIVE_CONSUMER_PLUGIN_DLL=flutter_design_windows_plugin.dll'

        $exeSource = Join-Path $runtime 'flutter_design_consumer_smoke.exe'
        $exe = Join-Path $runtime 'flutter_design_native_consumer_suite.exe'
        Move-Item -LiteralPath $exeSource -Destination $exe -Force

        $redistRoot = Join-Path $sdk 'visual-studio-build-tools-vs2022/VC/Redist/MSVC'
        $redist = Get-ChildItem -LiteralPath $redistRoot -Directory |
            Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } |
            Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
        Copy-Item (Join-Path $redist.FullName 'debug_nonredist/x64/Microsoft.VC143.DebugCRT/*.dll') $runtime
        Copy-Item (Join-Path $sdk 'windows-sdk/bin/x64/ucrt/ucrtbased.dll') $runtime

        $env:FLUTTER_DESIGN_EVIDENCE_DIR = $evidence
        # Hidden launch keeps the probe off the foreground desktop; only this PID
        # is tracked and stopped below.
        $process = Start-Process -FilePath $exe -WorkingDirectory $runtime -WindowStyle Hidden -PassThru `
            -RedirectStandardOutput (Join-Path $evidence 'stdout.log') `
            -RedirectStandardError (Join-Path $evidence 'stderr.log')

        $result = Join-Path $evidence 'native-consumer-result.txt'
        $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
        while (-not (Test-Path -LiteralPath $result) -and (Get-Date) -lt $deadline) {
            $process.Refresh()
            if ($process.HasExited) { throw "Consumer probe exited early: $($process.ExitCode). Evidence: $evidence" }
            Start-Sleep -Milliseconds 250
        }
        if (-not (Test-Path -LiteralPath $result)) { throw "Consumer probe timed out. Evidence: $evidence" }
        if ((Get-Content -LiteralPath $result -Raw).Trim() -ne 'PASS') {
            throw "Consumer probe reported FAIL. Evidence: $evidence"
        }
        $detail = Get-Content -LiteralPath (Join-Path $evidence 'native-consumer-detail.txt') -Raw
        Write-Output "NATIVE_CONSUMER_PASS=$runtime"
        Write-Output $detail
    } finally {
        Pop-Location
    }
} finally {
    if ($process -and -not $process.HasExited) { $process.Kill() }
    Remove-Item Env:FLUTTER_DESIGN_EVIDENCE_DIR -ErrorAction SilentlyContinue

    # The tracked fixture must be exactly as it was: this gate only reads it.
    $fixtureAfter = @(Get-FixtureState -Path $fixture)
    $unchanged = ($fixtureBefore.Count -eq $fixtureAfter.Count) -and
        (($fixtureBefore -join "`n") -eq ($fixtureAfter -join "`n"))
    $guard = if ($unchanged) { 'UNTOUCHED' } else { 'CHANGED' }
    Set-Content -LiteralPath (Join-Path $evidence 'fixture-guard.txt') -Value $guard
    Write-Output "NATIVE_CONSUMER_FIXTURE=$guard"
    if (-not $unchanged) {
        throw 'The tracked consumer fixture changed during the run; inspect it before trusting the evidence.'
    }
}
