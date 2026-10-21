#requires -Version 7.0
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$OutputEncoding = [Text.UTF8Encoding]::new($false)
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
        --driver=test_driver/web_page_native_driver.dart `
        --target=integration_test/web_page_native_test.dart `
        --dart-define=INTEGRATION_TEST_SHOULD_REPORT_RESULTS_TO_NATIVE=false
    if ($LASTEXITCODE -ne 0) { throw 'Windows AppWebPage native Profile integration test failed.' }
    Write-Output "WEBPAGE_NATIVE_EVIDENCE=$(Join-Path $root 'build/web_page_native_windows.json')"
} finally {
    Pop-Location
}
