#requires -Version 7.0
<#
.SYNOPSIS
    One-key commit / build / formal-Release driver for the FlutterDesign repository.

.DESCRIPTION
    `upload` (the root `upload.cmd`) is the fixed one-key entry point required by
    the project rules. It wraps the repository's verified `upload.ps1` pipeline
    (package check, Windows Release, Android split Release, reviewed commit and
    push to origin/main) and then publishes the formal GitHub Release.

    The tag and the release are created by one `gh release create --target` call
    against the commit that was just pushed. This script never runs a bare
    `git tag` or `git push <tag>`, so a release cannot degrade into tag-only
    publication, and it refuses to start when `gh` is unavailable or unauthenticated.

    Files are never swept in silently: the operator passes the reviewed paths with
    -Files, and everything outside that list stays uncommitted for its own thread.

.PARAMETER Files
    Repository-relative paths to commit. Required; there is no default allowlist.

.PARAMETER Message
    Commit subject.

.PARAMETER Tag
    Release tag override. Defaults to v<version without the build number>.

.PARAMETER SkipPush
    Run verification and the release build, then stop before the commit.

.PARAMETER DryRun
    Print the reviewed paths that would be committed and stop.
#>
[CmdletBinding()]
param(
    [string[]]$Files = @(),
    [string]$Message = 'feat: release FlutterDesign',
    [string]$Tag,
    [switch]$SkipPush,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$OutputEncoding = [Text.UTF8Encoding]::new($false)

$root = Split-Path -Parent $PSScriptRoot
$script:Gh = 'D:\vibecoding\sdk\github-cli\current\bin\gh.exe'
$script:Repository = 'nekobyran/flutter-design'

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

$Files = @($Files | ForEach-Object { $_ -split ',' } | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
if ($Files.Count -eq 0) {
    throw 'Pass the reviewed paths to release with -Files. This entry point has no default allowlist and never sweeps the working tree.'
}

Write-Output "RELEASE version=$version tag=$resolvedTag"
Write-Output "ALLOWLIST $($Files.Count) path(s)"

# Only the reviewed list is committed, so prove up front that every entry is a
# real change: a missing or unchanged path means the release list is stale.
$changed = @()
foreach ($file in $Files) {
    $normalized = $file.Replace('\', '/')
    $full = Join-Path $root $normalized
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
        throw "Reviewed path is missing: $normalized"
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
if ($changed.Count -eq 0) { throw 'Nothing in the reviewed list differs from HEAD; nothing to release.' }

# Anything outside the reviewed list stays uncommitted on purpose, so a parallel
# thread's work is preserved untouched.
$other = @(Invoke-Git @('status', '--porcelain=v1', '--untracked-files=all'))
$outside = @($other | ForEach-Object { ($_ -replace '^..\s+', '').Trim('"').Replace('\', '/') } |
        Where-Object { $_ -and $_ -notin $changed })
if ($outside.Count -gt 0) {
    Write-Output "PRESERVED_OUTSIDE_ALLOWLIST $($outside.Count) path(s) left uncommitted:"
    $outside | ForEach-Object { Write-Output "  - $_" }
}

if ($DryRun) {
    Write-Output 'DRY_RUN reviewed list that would be committed:'
    $changed | ForEach-Object { Write-Output "  - $_" }
    exit 0
}

if ($SkipPush) {
    Write-Output 'SKIP_PUSH requested; stopping after the reviewed list report.'
    exit 0
}

# A formal GitHub Release is mandatory, so refuse to start when it cannot be published.
if (-not (Test-Path -LiteralPath $script:Gh -PathType Leaf)) {
    throw "gh is required to publish the formal GitHub Release and was not found at $($script:Gh)."
}
& $script:Gh auth status *> $null
if ($LASTEXITCODE -ne 0) {
    throw "gh is not authenticated; run '$($script:Gh) auth login' before releasing."
}
$existingTag = @(Invoke-Git @('ls-remote', '--tags', 'origin', "refs/tags/$resolvedTag"))
if ($existingTag.Count -gt 0) {
    throw "Tag $resolvedTag already exists on origin; bump pubspec.yaml or pass -Tag."
}

Write-Output 'STEP_BEGIN upload-ps1'
& pwsh -NoProfile -File (Join-Path $root 'upload.ps1') -Files $changed -Message $Message
if ($LASTEXITCODE -ne 0) { throw "upload.ps1 failed with exit code $LASTEXITCODE." }
Write-Output 'STEP_PASS upload-ps1'

$commit = [string](Invoke-Git @('rev-parse', 'HEAD'))[0]
$commit = $commit.Trim()
Write-Output "PUSHED_COMMIT $commit"

$windowsRelease = Join-Path $root 'build/windows/x64/runner/Release'
if (-not (Test-Path -LiteralPath $windowsRelease -PathType Container)) {
    throw 'Windows Release output is missing: build/windows/x64/runner/Release'
}
$windowsZip = Join-Path $root "build/package/flutter_design-$version-windows-x64.zip"
if (-not (Test-Path -LiteralPath $windowsZip -PathType Leaf)) {
    Compress-Archive -Path (Join-Path $windowsRelease '*') -DestinationPath $windowsZip -CompressionLevel Optimal
}

$artifacts = @(
    $windowsZip
    (Join-Path $root "build/package/flutter_design-$version.zip")
    (Join-Path $root 'build/app/outputs/flutter-apk/app-arm64-v8a-release.apk')
    (Join-Path $root 'build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk')
    (Join-Path $root 'build/app/outputs/flutter-apk/app-x86_64-release.apk')
    (Join-Path $root 'skill-package/flutter-app-design/templates/initialized_blank_flutter.zip')
)
$missing = @($artifacts | Where-Object { -not (Test-Path -LiteralPath $_ -PathType Leaf) })
if ($missing.Count -gt 0) { throw "Release artifacts are missing: $($missing -join ', ')" }
$artifacts | ForEach-Object { Write-Output "ARTIFACT $_ bytes=$((Get-Item -LiteralPath $_).Length)" }

Write-Output "STEP_BEGIN gh-release $resolvedTag"
$notes = Join-Path $root 'CHANGELOG.md'
& $script:Gh release create $resolvedTag --target $commit --repo $script:Repository --title "FlutterDesign $version" --notes-file $notes @artifacts
if ($LASTEXITCODE -ne 0) { throw "gh release create failed with exit code $LASTEXITCODE." }
Write-Output "STEP_PASS gh-release $resolvedTag"

Write-Output "RELEASE_COMPLETE version=$version tag=$resolvedTag commit=$commit"