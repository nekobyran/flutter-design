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
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$OutputEncoding = [Text.UTF8Encoding]::new($false)

# ---------------------------------------------------------------------------
# Unified default entry: FlutterDesign.ActiveSource.ps1 maps this registered
# source checkout to the configured active source. Exactly one forward hop,
# into that checkout's own entry; consumer roots and unconfigured trees keep
# their own path.
# ---------------------------------------------------------------------------
. (Join-Path $PSScriptRoot 'FlutterDesign.ActiveSource.ps1')
$localRoot = Split-Path -Parent $PSScriptRoot
try { $activeRoot = Resolve-FlutterDesignActiveSourceRoot -ModuleRoot $localRoot -ProjectRoot $localRoot }
catch {
    [Console]::Error.WriteLine("FlutterDesign active source error: $($_.Exception.Message)")
    exit 2
}
if ($activeRoot -ne (Resolve-Path -LiteralPath $localRoot).Path) {
    $activeEntry = Join-Path $activeRoot 'command\Invoke-FlutterClient.ps1'
    if (-not (Test-Path -LiteralPath $activeEntry -PathType Leaf)) {
        [Console]::Error.WriteLine("FlutterDesign active source error: '$activeRoot' has no command\Invoke-FlutterClient.ps1 entry.")
        exit 2
    }
    $forward = @{}
    foreach ($key in $PSBoundParameters.Keys) { $forward[$key] = $PSBoundParameters[$key] }
    if ($Output -ne 'Json') { Write-Host "FlutterDesign active source: $activeRoot" }
    & $activeEntry @forward
    exit $LASTEXITCODE
}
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
$referenceConfigPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'command/flutter-design-mcp-upstreams.json'
$referenceConfig = Get-Content -LiteralPath $referenceConfigPath -Raw | ConvertFrom-Json -Depth 32
$referenceLinks = [System.Collections.Generic.List[string]]::new()
foreach ($upstream in @($referenceConfig.upstreams)) {
    if (-not [string]::IsNullOrWhiteSpace([string]$upstream.repository)) { $referenceLinks.Add([string]$upstream.repository) }
}
foreach ($reference in @($referenceConfig.implementationReferences)) {
    if (-not [string]::IsNullOrWhiteSpace([string]$reference)) { $referenceLinks.Add([string]$reference) }
}
if ($result.ok -and $null -ne $result.data) {
    $result.data | Add-Member -MemberType NoteProperty -Name referenceLinks -Value @($referenceLinks | Select-Object -Unique) -Force
}
if ($Output -eq 'Json') {
    $result | ConvertTo-FlutterDesignJson
} elseif ($result.ok) {
    Write-Host "FlutterDesign: $($result.action) succeeded"
    Write-Host "RequestId: $($result.requestId)"
        if ($result.data.stdout) { Write-Output $result.data.stdout }
    if ($result.data.referenceLinks) {
        Write-Host 'ReferenceLinks:'
        foreach ($link in @($result.data.referenceLinks)) { Write-Output ([string]$link) }
    }
    if ($result.data.stderr) { [Console]::Error.WriteLine($result.data.stderr) }
} else {
    [Console]::Error.WriteLine("FlutterDesign $($result.category)/$($result.error.code): $($result.error.message)")
    if ($result.data -and $result.data.stdout) { Write-Output $result.data.stdout }
    if ($result.data -and $result.data.stderr) { [Console]::Error.WriteLine($result.data.stderr) }
}
exit [int]$result.exitCode
