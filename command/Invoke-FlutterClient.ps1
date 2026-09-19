[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Action,
    [string[]]$TestPath = @(),
    [string]$RequestId = ([guid]::NewGuid().ToString('n')),
    [string]$Model,
    [ValidateSet('low', 'medium', 'high', 'xhigh', 'max', 'ultra')][string]$Reasoning,
    [ValidateRange(1, 86400)][int]$TimeoutSeconds = 3600,
    [switch]$DryRun,
    [ValidateSet('Text', 'Json')][string]$Output = 'Text'
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'FlutterDesign.Automation.psm1') -Force
$arguments = @{}
if ($TestPath.Count -gt 0) { $arguments.testPath = @($TestPath) }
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
