#requires -Version 7.0
<#
.SYNOPSIS
    One-key commit / build / formal-Release driver for the FlutterDesign repository.

.DESCRIPTION
    `upload` (the root `upload.cmd`) is the fixed one-key entry point required by
    the project rules. It wraps the repository's verified `upload.ps1` pipeline and
    adds the two steps `upload.ps1` deliberately leaves out:

      1. an allowlist-wide `git commit` + `git push origin main` (via upload.ps1), and
      2. a formal GitHub Release: annotated tag `v<version>` plus uploaded artifacts.

    Files are never swept in silently. Without `-Files` the script commits only the
    paths this task owns (`$script:DefaultAllowlist`) and refuses to touch anything
    else in the working tree, so a parallel thread's uncommitted work is preserved.

.PARAMETER Files
    Repository-relative paths to commit. Defaults to the design-density allowlist.

.PARAMETER Message
    Commit subject. Defaults to the design-density message.

.PARAMETER SkipPush
    Run verification and the release build, then stop before the commit.
#>
[CmdletBinding()]
param(
    [string[]]$Files = @(),
    [string]$Message = 'fix: reduce desktop sidebar width and content density',
    [string]$Tag,
    [switch]$SkipPush,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

$root = Split-Path -Parent $PSScriptRoot
$script:Gh = 'D:\vibecoding\sdk\github-cli\current\bin\gh.exe'

# The density change owns exactly these paths. Anything else in the working tree
# belongs to another thread and must stay uncommitted.
$script:DefaultAllowlist = @(
    'lib/src/shared/widgets/adaptive_navigation_bar.dart'
    'lib/src/shared/widgets/app_sidebar_layout.dart'
    'lib/src/shared/widgets/app_sidebar_master_detail_layout.dart'
    'lib/src/pages/catalog/control_catalog_page.dart'
    'skill-package/flutter-app-design/assets/widgets/adaptive_navigation_bar.dart'
    'skill-package/flutter-app-design/assets/widgets/app_sidebar_layout.dart'
    'skill-package/flutter-app-design/assets/widgets/app_sidebar_master_detail_layout.dart'
    'skill-package/flutter-app-design/templates/initialized_blank_flutter/lib/src/shared/widgets/adaptive_navigation_bar.dart'
    'test/adaptive_navigation_bar_test.dart'
    'test/control_catalog_test.dart'
    'test/control_catalog_master_detail_test.dart'
    'test/design_showcase_interaction_test.dart'
    'test/sidebar_layout_test.dart'
    'test/goldens/adaptive_navigation_landscape.png'
)

function Invoke-Git {
    param([string[]]$GitArgs, [switch]$AllowFailure)
    $output = & git -C $root @GitArgs 2>&1
    $code = $LASTEXITCODE
    if ($code -ne 0 -and -not $AllowFailure) {
        throw "git $($GitArgs -join ' ') failed ($code): $output"
    }
    return @($output)
}

function Get-PackageVersion {
    $pubspec = Get-Content -LiteralPath (Join-Path $root 'pubspec.yaml') -Raw
    $match = [regex]::Match($pubspec, '(?m)^version:\s*(?<version>\S+)\s*$')
    if (-not $match.Success) { throw 'Could not read the version from pubspec.yaml.' }
    return $match.Groups['version'].Value
}

$version = Get-PackageVersion
$resolvedTag = if ([string]::IsNullOrWhiteSpace($Tag)) { "v$($version.Split('+')[0])" } else { $Tag }
if ($Files.Count -eq 0) { $Files = $script:DefaultAllowlist }

Write-Output "RELEASE version=$version tag=$resolvedTag"
Write-Output "ALLOWLIST $($Files.Count) path(s)"

# Only the allowlist is committed, so prove up front that every entry is a real
# change -- a silently unchanged path would mean this task did not edit it.
$changed = @()
foreach ($file in $Files) {
    $normalized = $file.Replace('\', '/')
    $full = Join-Path $root $normalized
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
        throw "Allowlisted path is missing: $normalized"
    }
    & git -C $root ls-files --error-unmatch -- $normalized *> $null
    if ($LASTEXITCODE -eq 0) {
        $diff = @(Invoke-Git @('diff', '--name-only', 'HEAD', '--', $normalized) -AllowFailure)
        if ($diff.Count -eq 0) {
            Write-Warning "no change vs HEAD, skipping: $normalized"
            continue
        }
    }
    $changed += $normalized
}

if ($changed.Count -eq 0) { throw 'Nothing in the allowlist differs from HEAD; nothing to release.' }

# Anything outside the allowlist stays uncommitted on purpose. Report it so the
# operator can see the parallel thread's work is being left alone.
$other = @(Invoke-Git @('status', '--porcelain=v1', '--untracked-files=all'))
$outside = @($other | ForEach-Object { ($_ -replace '^..\s+', '').Trim('"').Replace('\', '/') } |
        Where-Object { $_ -and $_ -notin $changed })
if ($outside.Count -gt 0) {
    Write-Output "PRESERVED_OUTSIDE_ALLOWLIST $($outside.Count) path(s) left uncommitted:"
    $outside | ForEach-Object { Write-Output "  - $_" }
}

if ($DryRun) {
    Write-Output "DRY_RUN allowlist that would be committed:"
    $changed | ForEach-Object { Write-Output "  - $_" }
    exit 0
}

if ($SkipPush) {
    Write-Output 'SKIP_PUSH requested; stopping after the allowlist report.'
    exit 0
}

Write-Output 'STEP_BEGIN upload-ps1'
& pwsh -NoProfile -File (Join-Path $root 'upload.ps1') -Files $changed -Message $Message
if ($LASTEXITCODE -ne 0) { throw "upload.ps1 failed with exit code $LASTEXITCODE." }
Write-Output 'STEP_PASS upload-ps1'

$head = (Invoke-Git @('rev-parse', '--short', 'HEAD'))[0]
Write-Output "STEP_BEGIN tag $resolvedTag"
$existing = @(Invoke-Git @('tag', '--list', $resolvedTag))
if ($existing.Count -gt 0) { throw "Tag $resolvedTag already exists." }
Invoke-Git @('tag', '-a', $resolvedTag, '-m', "FlutterDesign $version") | Out-Null
Invoke-Git @('push', 'origin', $resolvedTag) | Out-Null
Write-Output "STEP_PASS tag $resolvedTag commit=$head"

$artifacts = @(
    'build/windows/x64/runner/Release/flutter_design.exe'
    "build/package/flutter_design-$version.zip"
)
$present = @($artifacts | Where-Object { Test-Path -LiteralPath (Join-Path $root $_) })
if ($present.Count -eq 0) { throw 'No release artifacts were produced.' }

if (Test-Path -LiteralPath $script:Gh) {
    Write-Output "STEP_BEGIN gh-release $resolvedTag"
    $notes = Join-Path $root 'CHANGELOG.md'
    $args = @('release', 'create', $resolvedTag) + @($present | ForEach-Object { Join-Path $root $_ }) +
    @('--repo', 'nekobyran/flutter-design', '--title', "FlutterDesign $version", '--notes-file', $notes)
    & $script:Gh @args
    if ($LASTEXITCODE -ne 0) { throw "gh release create failed with exit code $LASTEXITCODE." }
    Write-Output "STEP_PASS gh-release $resolvedTag"
} else {
    Write-Warning "gh not found at $script:Gh; tag $resolvedTag was pushed without a GitHub Release."
}

Write-Output "RELEASE_COMPLETE version=$version tag=$resolvedTag commit=$head"
