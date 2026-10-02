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

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$dart = Join-Path 'D:\vibecoding\sdk\flutter' 'bin\cache\dart-sdk\bin\dart.exe'
if (-not (Test-Path -LiteralPath $dart -PathType Leaf)) {
    $dart = Join-Path 'H:\vibecoding\sdk\flutter' 'bin\cache\dart-sdk\bin\dart.exe'
}
if (-not (Test-Path -LiteralPath $dart -PathType Leaf)) {
    throw 'Flutter Dart SDK was not found under D:/vibecoding/sdk/flutter or H:/vibecoding/sdk/flutter.'
}

$argsList = [System.Collections.Generic.List[string]]::new()
foreach ($item in @('run', 'flutter_design:flutter_design_web_faststart', '--project-root', $ProjectRoot, '--output', $Output.ToLowerInvariant(), '--timeout-seconds', [string]$TimeoutSeconds)) {
    $argsList.Add([string]$item)
}
foreach ($asset in @($CriticalAsset)) {
    if (-not [string]::IsNullOrWhiteSpace($asset)) {
        $argsList.Add('--critical-asset')
        $argsList.Add([string]$asset)
    }
}
if (-not [string]::IsNullOrWhiteSpace($CriticalAssetJson)) {
    $argsList.Add('--critical-asset-json')
    $argsList.Add($CriticalAssetJson)
}
if ($Benchmark) { $argsList.Add('--benchmark') }
if ($DryRun) { $argsList.Add('--dry-run') }

Push-Location $repoRoot
try {
    & $dart @argsList
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
