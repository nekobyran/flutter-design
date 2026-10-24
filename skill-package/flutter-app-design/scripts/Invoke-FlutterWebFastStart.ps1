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

function Resolve-DartExecutable {
    $command = Get-Command dart -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }

    foreach ($root in @(
        $env:FLUTTER_ROOT,
        'D:\vibecoding\sdk\flutter',
        'H:\vibecoding\sdk\flutter'
    )) {
        if ([string]::IsNullOrWhiteSpace($root)) { continue }
        $candidate = Join-Path $root 'bin\dart.bat'
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
    }

    throw 'Dart executable was not found.'
}

$resolvedProjectRoot = (Resolve-Path -LiteralPath $ProjectRoot).Path
$dart = Resolve-DartExecutable
$repositoryRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..\..')).Path
$sourceExecutable = Join-Path $repositoryRoot 'bin\flutter_design_web_faststart.dart'
$useRepositoryExecutable = Test-Path -LiteralPath $sourceExecutable -PathType Leaf
$workingDirectory = if ($useRepositoryExecutable) { $repositoryRoot } else { $resolvedProjectRoot }

$arguments = [System.Collections.Generic.List[string]]::new()
$arguments.Add('run')
$arguments.Add($(if ($useRepositoryExecutable) { 'bin/flutter_design_web_faststart.dart' } else { 'flutter_design:flutter_design_web_faststart' }))
$arguments.Add('--project-root')
$arguments.Add($resolvedProjectRoot)

foreach ($asset in $CriticalAsset) {
    if ([string]::IsNullOrWhiteSpace($asset)) { continue }
    $arguments.Add('--critical-asset')
    $arguments.Add($asset)
}

if (-not [string]::IsNullOrWhiteSpace($CriticalAssetJson)) {
    $arguments.Add('--critical-asset-json')
    $arguments.Add($CriticalAssetJson)
}
if ($Benchmark) { $arguments.Add('--benchmark') }
if ($DryRun) { $arguments.Add('--dry-run') }
$arguments.Add('--output')
$arguments.Add($Output.ToLowerInvariant())
$arguments.Add('--timeout-seconds')
$arguments.Add([string]$TimeoutSeconds)

Push-Location $workingDirectory
try {
    & $dart @arguments
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
