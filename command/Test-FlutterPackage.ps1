#requires -Version 7.0
[CmdletBinding()]
param(
    [switch]$SkipRootTests
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$root = Split-Path -Parent $PSScriptRoot
$consumer = Join-Path $root 'tool/package_consumer_smoke'
$env:LOCALAPPDATA = 'D:\vibecoding\sdk\localappdata'
New-Item -ItemType Directory -Force -Path $env:LOCALAPPDATA | Out-Null

function Invoke-Step([string]$Name, [scriptblock]$Action) {
    Write-Output "STEP_BEGIN $Name"
    & $Action
    if ($LASTEXITCODE -ne 0) { throw "$Name failed with exit code $LASTEXITCODE" }
    Write-Output "STEP_PASS $Name exit=0"
}

function Invoke-ConsumerTest([string]$TestFile) {
    $maxAttempts = 2
    for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
        $lines = @(& flutter test --no-pub --concurrency=1 $TestFile 2>&1)
        $exitCode = $LASTEXITCODE
        $lines | ForEach-Object { Write-Output $_ }
        if ($exitCode -eq 0) { return }

        $text = $lines -join "`n"
        $hostFailure = $text -match 'Connection closed before test suite loaded|did not complete|flutter_tester(?:\.exe)? did not complete'
        if (-not $hostFailure -or $attempt -ge $maxAttempts) {
            $global:LASTEXITCODE = $exitCode
            return
        }

        Write-Output "Consumer Flutter test host failed; retrying $([IO.Path]::GetFileName($TestFile)) in isolation."
    }
}


Push-Location $root
try {
    Invoke-Step 'format-check' { dart format --output=none --set-exit-if-changed lib test tool/package_consumer_smoke }
    Invoke-Step 'analyze-root' { flutter analyze --no-pub }
    if (-not $SkipRootTests) {
                Invoke-Step 'test-root' { pwsh -NoProfile -File (Join-Path $root 'command/Invoke-FlutterClient.ps1') -Action Test }

    }
    Push-Location $consumer
    try {
        Invoke-Step 'consumer-pub-get' { flutter pub get }
        Invoke-Step 'consumer-analyze' { flutter analyze --no-pub }
                        $consumerTests = Get-ChildItem -Path (Join-Path $consumer 'test') -Filter '*.dart' -File | Sort-Object Name
                foreach ($testFile in $consumerTests) {
            $testName = "consumer-test:$($testFile.Name)"
            Invoke-Step $testName { Invoke-ConsumerTest $testFile.FullName }
        }



    } finally {
        Pop-Location
    }
    Invoke-Step 'package-dry-run' { dart pub publish --dry-run --ignore-warnings }
} finally {
    Pop-Location
}
