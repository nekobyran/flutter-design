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
$preferredLocalAppData = 'D:\vibecoding\sdk\localappdata'
$env:LOCALAPPDATA = if (Test-Path -LiteralPath 'D:\vibecoding\sdk') {
    $preferredLocalAppData
} else {
    Join-Path $root 'build/package-localappdata'
}
New-Item -ItemType Directory -Force -Path $env:LOCALAPPDATA | Out-Null

function Invoke-Step([string]$Name, [scriptblock]$Action) {
    Write-Output "STEP_BEGIN $Name"
    & $Action
    if ($LASTEXITCODE -ne 0) {
        throw "$Name failed with exit code $LASTEXITCODE"
    }
    Write-Output "STEP_PASS $Name exit=0"
}

function Invoke-ConsumerTest([string]$TestFile) {
    $maxAttempts = 2
    for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
        $lines = @(& flutter test --no-pub --concurrency=1 $TestFile 2>&1)
        $exitCode = $LASTEXITCODE
        $lines | ForEach-Object { Write-Output $_ }
        if ($exitCode -eq 0) {
            return
        }

        $text = $lines -join "`n"
        $hostFailure = $text -match 'Connection closed before test suite loaded|did not complete|flutter_tester(?:\.exe)? did not complete'
        if (-not $hostFailure -or $attempt -ge $maxAttempts) {
            $global:LASTEXITCODE = $exitCode
            return
        }

        Write-Output "Consumer Flutter test host failed; retrying $([IO.Path]::GetFileName($TestFile)) in isolation."
    }
}

function New-PackageArchive {
    $pubspec = Get-Content -LiteralPath (Join-Path $root 'pubspec.yaml') -Raw
    $match = [regex]::Match($pubspec, '(?m)^version:\s*(?<version>\S+)\s*$')
    if (-not $match.Success) {
        throw 'pubspec.yaml does not contain a package version.'
    }

    $version = $match.Groups['version'].Value
    $output = Join-Path $root 'build/package'
    $stage = Join-Path $output "flutter_design-$version"
    $archive = Join-Path $output "flutter_design-$version.zip"

    if (Test-Path -LiteralPath $stage) {
        Remove-Item -LiteralPath $stage -Recurse -Force
    }
    if (Test-Path -LiteralPath $archive) {
        Remove-Item -LiteralPath $archive -Force
    }

    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    Copy-Item -LiteralPath @(
        (Join-Path $root 'CHANGELOG.md'),
        (Join-Path $root 'LICENSE'),
        (Join-Path $root 'README.md'),
        (Join-Path $root 'analysis_options.yaml'),
        (Join-Path $root 'dart_test.yaml'),
        (Join-Path $root 'pubspec.yaml')
    ) -Destination $stage
    Copy-Item -LiteralPath (Join-Path $root 'lib') -Destination $stage -Recurse

    $skillSource = Join-Path $root 'skill-package/flutter-app-design'
    $skillTarget = Join-Path $stage 'skill-package/flutter-app-design'
    New-Item -ItemType Directory -Force -Path $skillTarget | Out-Null
    Copy-Item -LiteralPath @(
        (Join-Path $skillSource 'SKILL.md'),
        (Join-Path $skillSource 'component_index.json'),
        (Join-Path $skillSource 'standard_template_manifest.json')
    ) -Destination $skillTarget
        foreach ($directory in @('assets', 'references', 'scripts', 'templates', 'tools')) {
        Copy-Item -LiteralPath (Join-Path $skillSource $directory) -Destination $skillTarget -Recurse
    }

    Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $archive -CompressionLevel Optimal
    $item = Get-Item -LiteralPath $archive
    Write-Output "PACKAGE_ARCHIVE=$($item.FullName)"
    Write-Output "PACKAGE_ARCHIVE_BYTES=$($item.Length)"
}

Push-Location $root
try {
    Invoke-Step 'format-check' {
        dart format --output=none --set-exit-if-changed lib test tool/package_consumer_smoke
    }
        Invoke-Step 'analyze-root' { flutter analyze --no-pub lib test skill-package/flutter-app-design/assets }
    if (-not $SkipRootTests) {
        Invoke-Step 'test-root' {
            pwsh -NoProfile -File (Join-Path $root 'command/Invoke-FlutterClient.ps1') -Action Test
        }
    }

    Push-Location $consumer
    try {
        Invoke-Step 'consumer-pub-get' { flutter pub get }
        Invoke-Step 'consumer-analyze' { flutter analyze --no-pub }
        $consumerTests = Get-ChildItem -Path (Join-Path $consumer 'test') -Filter '*.dart' -File |
            Sort-Object Name
        foreach ($testFile in $consumerTests) {
            Invoke-Step "consumer-test:$($testFile.Name)" {
                Invoke-ConsumerTest $testFile.FullName
            }
        }
    } finally {
        Pop-Location
    }

    Invoke-Step 'package-dry-run' { dart pub publish --dry-run --ignore-warnings }
    Invoke-Step 'package-archive' { New-PackageArchive; $global:LASTEXITCODE = 0 }
} finally {
    Pop-Location
}
