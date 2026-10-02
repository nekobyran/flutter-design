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
$root = Split-Path -Parent $PSScriptRoot
$optimizer = Join-Path $root 'skill-package\flutter-app-design\scripts\Invoke-FlutterWebFastStart.ps1'
$invoke = @{
    ProjectRoot = $ProjectRoot
    CriticalAsset = @($CriticalAsset)
    Benchmark = $Benchmark
    DryRun = $DryRun
    Output = $Output
    TimeoutSeconds = $TimeoutSeconds
}
if (-not [string]::IsNullOrWhiteSpace($CriticalAssetJson)) {
    $invoke.CriticalAssetJson = $CriticalAssetJson
}
& $optimizer @invoke
exit $LASTEXITCODE
