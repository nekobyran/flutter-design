[CmdletBinding()]
param(
            [Parameter(Mandatory)][string]$Action,
    [string[]]$TestPath = @(),
    [string]$TargetProjectRoot,
            [string[]]$CriticalAsset = @(),
    [string]$CriticalAssetJson,
    [switch]$Benchmark,
    [string]$RequestId = ([guid]::NewGuid().ToString('n')),
    [string]$Model,
    [string]$Reasoning,
    [string]$TimeoutSeconds = '3600',
    [switch]$DryRun,
    [ValidateSet('Text', 'Json')][string]$Output = 'Text'
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'FlutterDesign.Automation.psm1') -Force
$arguments = @{}
if ($TestPath.Count -gt 0) { $arguments.testPath = @($TestPath) }
if (-not [string]::IsNullOrWhiteSpace($TargetProjectRoot)) { $arguments.targetProjectRoot = $TargetProjectRoot }
$criticalAssets = [System.Collections.Generic.List[string]]::new()
foreach ($asset in $CriticalAsset) { if (-not [string]::IsNullOrWhiteSpace($asset)) { $criticalAssets.Add([string]$asset) } }
if (-not [string]::IsNullOrWhiteSpace($CriticalAssetJson)) {
    foreach ($asset in @($CriticalAssetJson | ConvertFrom-Json)) {
        if (-not [string]::IsNullOrWhiteSpace([string]$asset)) { $criticalAssets.Add([string]$asset) }
    }
}
if ($criticalAssets.Count -gt 0) { $arguments.criticalAsset = @($criticalAssets) }
if ($Benchmark) { $arguments.benchmark = $true }
$invoke = @{ Action = $Action; Arguments = $arguments; ProjectRoot = (Split-Path -Parent $PSScriptRoot); RequestId = $RequestId; TimeoutSeconds = $TimeoutSeconds; DryRun = $DryRun }
if (-not [string]::IsNullOrWhiteSpace($Model)) { $invoke.Model = $Model }
if (-not [string]::IsNullOrWhiteSpace($Reasoning)) { $invoke.Reasoning = $Reasoning }
$result = Invoke-FlutterDesignAction @invoke
if ($Output -eq 'Json') {
    $result | ConvertTo-FlutterDesignJson
} elseif ($result.ok) {
    Write-Host "FlutterDesign: $($result.action) succeeded"
    Write-Host "RequestId: $($result.requestId)"
    if ($result.data.stdout) { Write-Output $result.data.stdout }
    if ($result.data.stderr) { [Console]::Error.WriteLine($result.data.stderr) }
} else {
    [Console]::Error.WriteLine("FlutterDesign $($result.category)/$($result.error.code): $($result.error.message)")
    if ($result.data -and $result.data.stdout) { Write-Output $result.data.stdout }
    if ($result.data -and $result.data.stderr) { [Console]::Error.WriteLine($result.data.stderr) }
}
exit [int]$result.exitCode
