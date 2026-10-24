#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$ProjectRoot = (Get-Location).Path,
    [switch]$DryRun,
    [switch]$SkipTemplate,
    [switch]$SkipPubGet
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

$dart = Join-Path 'D:\vibecoding\sdk\flutter\bin' 'dart.bat'
if (-not (Test-Path -LiteralPath $dart -PathType Leaf)) {
    $dartCommand = Get-Command dart -ErrorAction Stop
    $dart = $dartCommand.Source
}
$flutter = Join-Path 'D:\vibecoding\sdk\flutter\bin' 'flutter.bat'
if (-not (Test-Path -LiteralPath $flutter -PathType Leaf)) {
    $flutterCommand = Get-Command flutter -ErrorAction Stop
    $flutter = $flutterCommand.Source
}

$updater = Join-Path $repoRoot 'bin/flutter_design_update.dart'
if (-not (Test-Path -LiteralPath $updater -PathType Leaf)) {
    throw "FlutterDesign updater was not found: $updater"
}
$pwsh = 'C:\Users\Administrator\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe'
if (-not (Test-Path -LiteralPath $pwsh -PathType Leaf)) {
    $pwshCommand = Get-Command pwsh -ErrorAction Stop
    $pwsh = $pwshCommand.Source
}
$updateArguments = @(
    $updater,
    '--project-root', $resolvedProject,
    '--package-root', $repoRoot,
    '--flutter', $flutter,
    '--dart', $dart,
    '--pwsh', $pwsh
)
if ($DryRun) {
    $updateArguments += '--dry-run'
}
if ($SkipTemplate) {
    $updateArguments += '--skip-template'
}
if ($SkipPubGet) {
    $updateArguments += '--skip-pub-get'
}

$output = @(& $dart @updateArguments 2>&1)
$exitCode = $LASTEXITCODE
$output | ForEach-Object { Write-Output $_ }
if ($exitCode -ne 0) {
    throw "FlutterDesign update failed with exit code $exitCode"
}

Write-Output "FLUTTER_DESIGN_ROOT=$repoRoot"
Write-Output "FLUTTER_DESIGN_PROJECT=$resolvedProject"
if ($DryRun) {
    Write-Output 'FLUTTER_DESIGN_DRY_RUN=1'
    exit 0
}
Write-Output 'FLUTTER_DESIGN_UPDATED=1'
# Windows caption, backdrop and open-with channels belong to the transitive
# flutter_design_windows plugin. Pub resolves and registers it automatically;
# native plugin updates take effect after a full Windows rebuild.
Write-Output 'FLUTTER_DESIGN_NOTE=Native plugin changes require a full Windows rebuild; hot reload is not enough.'
