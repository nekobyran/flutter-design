#requires -Version 7.0
[CmdletBinding()]
param([int]$TimeoutSeconds = 120)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$sdk = 'D:\vibecoding\sdk'
Import-Module (Join-Path $PSScriptRoot 'FlutterDesign.Automation.psm1') -Force
& (Get-Module FlutterDesign.Automation) {
    param($SdkRoot)
    Initialize-PortableWindowsToolchain -Context ([pscustomobject]@{ SdkRoot = $SdkRoot }) | Out-Null
} $sdk
$env:CMAKE_BUILD_PARALLEL_LEVEL = '4'
$env:PUB_CACHE = Join-Path $sdk 'flutter-pub-cache'
$runtime = Join-Path $root ('build/native-material-runtime-' + (Get-Date -Format 'yyyyMMddHHmmss'))
$evidence = Join-Path $runtime 'evidence'
New-Item -ItemType Directory -Path $evidence -Force | Out-Null
Push-Location $root
try {
    & (Join-Path $sdk 'flutter-3.47.5/bin/flutter.bat') build windows --debug --target integration_test/material_native_test.dart --dart-define=INTEGRATION_TEST_SHOULD_REPORT_RESULTS_TO_NATIVE=false
    if ($LASTEXITCODE -ne 0) { throw 'Native material test build failed.' }
    Copy-Item (Join-Path $root 'build/windows/x64/runner/Debug/*') $runtime -Recurse
    $exe = Join-Path $runtime 'flutter_design_material_native_suite.exe'
    Move-Item -LiteralPath (Join-Path $runtime 'flutter_design.exe') -Destination $exe
    $redistRoot = Join-Path $sdk 'visual-studio-build-tools-vs2022/VC/Redist/MSVC'
    $redist = Get-ChildItem -LiteralPath $redistRoot -Directory | Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } | Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
    Copy-Item (Join-Path $redist.FullName 'debug_nonredist/x64/Microsoft.VC143.DebugCRT/*.dll') $runtime
    Copy-Item (Join-Path $sdk 'windows-sdk/bin/x64/ucrt/ucrtbased.dll') $runtime
    $env:FLUTTER_DESIGN_EVIDENCE_DIR = $evidence
    # Hidden launch keeps the window off the user's foreground desktop.
    $process = Start-Process -FilePath $exe -WorkingDirectory $runtime -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $evidence 'stdout.log') -RedirectStandardError (Join-Path $evidence 'stderr.log')
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    $result = Join-Path $evidence 'native-material-result.txt'
    while (-not (Test-Path -LiteralPath $result) -and (Get-Date) -lt $deadline) {
        $process.Refresh()
        if ($process.HasExited) { throw "Native material process exited: $($process.ExitCode). Evidence: $evidence" }
        Start-Sleep -Milliseconds 250
    }
    if (-not (Test-Path -LiteralPath $result)) { throw "Native material test timed out. Evidence: $evidence" }
    $verdict = (Get-Content -LiteralPath $result -Raw).Trim()
    if ($verdict -ne 'PASS') { throw "Native material test failed. Evidence: $evidence" }
    $detailPath = Join-Path $evidence 'native-material-detail.txt'
    $detail = if (Test-Path -LiteralPath $detailPath) { Get-Content -LiteralPath $detailPath -Raw } else { '' }
    if ($detail -match 'supported=false') {
        Write-Output "NATIVE_MATERIAL_SKIP=$evidence"
        Write-Output 'Host cannot arm the DWM backdrop; Flutter-layer evidence only, no native material proof.'
    } else {
        Write-Output "NATIVE_MATERIAL_PASS=$evidence"
    }
} finally {
    if ($process -and -not $process.HasExited) { $process.Kill() }
    Remove-Item Env:FLUTTER_DESIGN_EVIDENCE_DIR -ErrorAction SilentlyContinue
    Pop-Location
}
