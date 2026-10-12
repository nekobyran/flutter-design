#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$ProjectRoot,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

# The registered active source decides which checkout the pubspec path
# dependency must point at, so running this updater from either checkout uses
# the same source. The resolution is shared with the command entry scripts.
. (Join-Path $PSScriptRoot 'FlutterDesign.ActiveSource.ps1')
$repoRoot = Resolve-FlutterDesignActiveSourceRoot -ModuleRoot (Split-Path -Parent $PSScriptRoot) -ProjectRoot (Split-Path -Parent $PSScriptRoot)
$resolvedProject = (Resolve-Path -LiteralPath $ProjectRoot).Path
$pubspec = Join-Path $resolvedProject 'pubspec.yaml'
if (-not (Test-Path -LiteralPath $pubspec -PathType Leaf)) {
    throw "Flutter project pubspec.yaml was not found: $pubspec"
}

$flutter = Join-Path 'D:\vibecoding\sdk\flutter\bin' 'flutter.bat'
$dart = Join-Path 'D:\vibecoding\sdk\flutter\bin' 'dart.bat'
if (-not (Test-Path -LiteralPath $dart -PathType Leaf)) {
    $dartCommand = Get-Command dart -ErrorAction Stop
    $dart = $dartCommand.Source
}
if (-not (Test-Path -LiteralPath $flutter -PathType Leaf)) {
    $flutterCommand = Get-Command flutter -ErrorAction Stop
    $flutter = $flutterCommand.Source
}

$repoDescriptor = "flutter_design@{path: $($repoRoot.Replace('\', '/'))}"
$addArguments = @(
    'pub', 'add',
    '--directory', $resolvedProject,
    '--no-example',
    $repoDescriptor
)
if ($DryRun) {
    $addArguments += '--dry-run'
}

Write-Output "FLUTTER_DESIGN_ROOT=$repoRoot"
Write-Output "FLUTTER_DESIGN_PROJECT=$resolvedProject"
& $dart @addArguments
if ($LASTEXITCODE -ne 0) {
    throw "dart pub add failed with exit code $LASTEXITCODE"
}

if ($DryRun) {
    Write-Output 'FLUTTER_DESIGN_DRY_RUN=1'
    exit 0
}

Push-Location $resolvedProject
try {
    & $flutter pub upgrade flutter_design
    if ($LASTEXITCODE -ne 0) {
        throw "flutter pub upgrade failed with exit code $LASTEXITCODE"
    }
} finally {
    Pop-Location
}

Write-Output 'FLUTTER_DESIGN_UPDATED=1'
# Windows caption, backdrop and open-with channels belong to the transitive
# flutter_design_windows plugin. Pub resolves and registers it automatically;
# native plugin updates take effect after a full Windows rebuild.
# Template-owned shell files use update_standard_template.ps1 separately.
Write-Output 'FLUTTER_DESIGN_NOTE=Native plugin changes require a full Windows rebuild; hot reload is not enough.'
