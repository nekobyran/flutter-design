#requires -Version 7.0
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$sdk = 'D:\vibecoding\sdk'

Import-Module (Join-Path $PSScriptRoot 'FlutterDesign.Automation.psm1') -Force
& (Get-Module FlutterDesign.Automation) {
    param($SdkRoot)
    Initialize-PortableWindowsToolchain -Context ([pscustomobject]@{ SdkRoot = $SdkRoot }) | Out-Null
} $sdk

$env:CMAKE_BUILD_PARALLEL_LEVEL = '1'
$env:PUB_CACHE = Join-Path $sdk 'flutter-pub-cache'

Push-Location $root
try {
    & (Join-Path $sdk 'flutter/bin/flutter.bat') drive --profile -d windows `
        --driver=test_driver/glass_navigation_performance_driver.dart `
        --target=integration_test/glass_navigation_performance_native_test.dart `
        --dart-define=INTEGRATION_TEST_SHOULD_REPORT_RESULTS_TO_NATIVE=false
    if ($LASTEXITCODE -ne 0) { throw 'Windows glass navigation Profile integration test failed.' }
    Write-Output "GLASS_NAV_PERFORMANCE_EVIDENCE=$(Join-Path $root 'build/glass_navigation_performance_windows.json')"
} finally {
    Pop-Location
}
