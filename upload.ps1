#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string[]]$Files,
    [string]$Message = 'Update FlutterDesign'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$root = Split-Path -Parent $PSCommandPath
$Files = @($Files | ForEach-Object { $_ -split ',' } | ForEach-Object { $_ })

function Invoke-Git([string[]]$GitArgs) {
    & git -C $root @GitArgs
    if ($LASTEXITCODE -ne 0) {
        throw "git $($GitArgs -join ' ') failed with exit code $LASTEXITCODE"
    }
}

function Invoke-Step([string]$Name, [string]$FilePath, [string[]]$Arguments) {
    Write-Output "STEP_BEGIN $Name"
    & $FilePath @Arguments
    $code = $LASTEXITCODE
    if ($code -ne 0) {
        throw "$Name failed with exit code $code"
    }
    Write-Output "STEP_PASS $Name exit=0"
}

$relativeFiles = @()
$stagedByUpload = $false
$commitCreated = $false

try {
    $repositoryRoot = (& git -C $root rev-parse --show-toplevel).Trim()
    if ($LASTEXITCODE -ne 0 -or -not [string]::Equals(
        [IO.Path]::GetFullPath($repositoryRoot).TrimEnd('\'),
        [IO.Path]::GetFullPath($root).TrimEnd('\'),
        [StringComparison]::OrdinalIgnoreCase
    )) {
        throw 'upload must run from the FlutterDesign repository root.'
    }

    $branch = (& git -C $root branch --show-current).Trim()
    if ($LASTEXITCODE -ne 0 -or $branch -ne 'main') {
        throw "Expected the existing main branch; current branch is '$branch'."
    }

    $upstream = (& git -C $root rev-parse --abbrev-ref '@{upstream}').Trim()
    if ($LASTEXITCODE -ne 0 -or $upstream -ne 'origin/main') {
        throw "Expected origin/main as upstream; current upstream is '$upstream'."
    }

    $staged = & git -C $root diff --cached --quiet
    if ($LASTEXITCODE -ne 0) {
        throw 'The Git index is not empty. Commit or unstage existing staged work first.'
    }

    Write-Output 'STEP_BEGIN sync-origin-main'
    & git -C $root fetch origin main
    if ($LASTEXITCODE -ne 0) {
        throw "git fetch origin main failed with exit code $LASTEXITCODE"
    }
    $counts = (& git -C $root rev-list --left-right --count HEAD...origin/main).Trim() -split '\s+'
    if ($LASTEXITCODE -ne 0 -or $counts.Count -ne 2 -or $counts[0] -ne '0' -or $counts[1] -ne '0') {
        throw "Local main must exactly match origin/main before upload; ahead/behind='$($counts -join '/')'."
    }
    Write-Output 'STEP_PASS sync-origin-main exit=0'

    foreach ($file in $Files) {
        $normalized = $file.Replace('\', '/')
        if ([IO.Path]::IsPathRooted($file) -or $normalized -match '(^|/)\.\.?(/|$)' -or $normalized -notmatch '^[A-Za-z0-9._/-]+$') {
            throw "Use a repository-relative ASCII path without parent traversal: '$file'."
        }
        $fullPath = Join-Path $root $normalized
        if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) {
            throw "Allowlisted file does not exist: '$normalized'."
        }

        $tracked = & git -C $root ls-files --error-unmatch -- $normalized 2>$null
        $trackedCode = $LASTEXITCODE
        if ($trackedCode -eq 0) {
            & git -C $root diff --quiet HEAD -- $normalized
            if ($LASTEXITCODE -eq 0) {
                throw "Allowlisted file has no changes: '$normalized'."
            }
        } else {
            $status = & git -C $root status --porcelain=v1 --untracked-files=all -- $normalized
            if ($LASTEXITCODE -ne 0 -or -not $status) {
                throw "Allowlisted file is not a visible Git change: '$normalized'."
            }
        }

        $relativeFiles += $normalized
    }

    $relativeFiles = @($relativeFiles | Sort-Object -Unique)
    if ($relativeFiles.Count -ne $Files.Count) {
        throw 'The allowlist contains duplicate paths.'
    }

    $snapshots = @{}
    foreach ($file in $relativeFiles) {
        $snapshots[$file] = [IO.File]::ReadAllBytes((Join-Path $root $file))
    }

    Invoke-Step 'package-verification' 'pwsh' @(
        '-NoProfile', '-File', (Join-Path $root 'command/Test-FlutterPackage.ps1')
    )
    Invoke-Step 'windows-release-build' 'pwsh' @(
        '-NoProfile', '-File', (Join-Path $root 'command/Invoke-FlutterClient.ps1'),
        '-Action', 'BuildWindowsRelease'
    )
    Invoke-Step 'android-release-build' 'pwsh' @(
        '-NoProfile', '-File', (Join-Path $root 'command/Invoke-FlutterClient.ps1'),
        '-Action', 'BuildAndroidReleaseSlim'
    )
    Push-Location -LiteralPath $root
    try {
        Invoke-Step 'web-release-build' 'D:\vibecoding\sdk\flutter\bin\flutter.bat' @(
            'build', 'web', '--release', '--wasm'
        )
    } finally { Pop-Location }

    foreach ($file in $relativeFiles) {
        $current = [IO.File]::ReadAllBytes((Join-Path $root $file))
        if (-not [System.Collections.StructuralComparisons]::StructuralEqualityComparer.Equals(
            $snapshots[$file],
            $current
        )) {
            throw "Allowlisted source changed during verification; review and rerun: '$file'."
        }
    }

    $pubspec = Get-Content -LiteralPath (Join-Path $root 'pubspec.yaml') -Raw
    $versionMatch = [regex]::Match($pubspec, '(?m)^version:\s*(?<version>\S+)\s*$')
    if (-not $versionMatch.Success) {
        throw 'Could not read package version from pubspec.yaml.'
    }

    $artifacts = @(
        "build/package/flutter_design-$($versionMatch.Groups['version'].Value).zip",
        'build/windows/x64/runner/Release/flutter_design.exe',
        'build/web/index.html',
        'build/web/flutter_bootstrap.js',
        'build/app/outputs/flutter-apk/app-arm64-v8a-release.apk',
        'build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk',
        'build/app/outputs/flutter-apk/app-x86_64-release.apk'
    )
    foreach ($artifact in $artifacts) {
        $artifactPath = Join-Path $root $artifact
        if (-not (Test-Path -LiteralPath $artifactPath -PathType Leaf)) {
            throw "Expected build artifact is missing: '$artifact'."
        }
        $item = Get-Item -LiteralPath $artifactPath
        if ($item.Length -le 0) {
            throw "Build artifact is empty: '$artifact'."
        }
        Write-Output "ARTIFACT $($item.FullName) bytes=$($item.Length)"
    }

    Invoke-Git (@('add', '--') + $relativeFiles)
    $stagedByUpload = $true
    $stagedFiles = @(& git -C $root diff --cached --name-only)
    if ($LASTEXITCODE -ne 0) {
        throw "Could not inspect staged files; exit code $LASTEXITCODE."
    }
    $expected = @($relativeFiles | Sort-Object)
    $actual = @($stagedFiles | ForEach-Object { $_.Replace('\', '/') } | Sort-Object)
    if (($expected -join '|') -ne ($actual -join '|')) {
        throw "Staged paths do not match the allowlist. Expected=[$($expected -join ', ')], actual=[$($actual -join ', ')]."
    }

    Invoke-Git @('diff', '--cached', '--check')
    Write-Output "STEP_BEGIN commit files=$($relativeFiles -join ',')"
    & git -C $root commit -m $Message
    if ($LASTEXITCODE -ne 0) {
        throw "git commit failed with exit code $LASTEXITCODE"
    }
    $stagedByUpload = $false
    $commitCreated = $true
    $commit = (& git -C $root rev-parse --short HEAD).Trim()
    Write-Output "COMMIT $commit"

    Write-Output 'STEP_BEGIN push-origin-main'
    & git -C $root push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "git push failed with exit code $LASTEXITCODE; local commit $commit is retained for retry."
    }
    Write-Output "STEP_PASS push-origin-main commit=$commit exit=0"
    Write-Output 'UPLOAD_COMPLETE: package, Windows Release, Android split Release, commit and push passed. No tag or GitHub Release was created.'
} catch {
    if ($stagedByUpload -and -not $commitCreated -and $relativeFiles.Count -gt 0) {
        & git -C $root reset -- $relativeFiles | Out-Null
        Write-Output 'ROLLBACK: removed only this script run allowlist from the Git index; source files were preserved.'
    }
    [Console]::Error.WriteLine("UPLOAD_FAILED: $($_.Exception.Message)")
    if ($commitCreated) {
        [Console]::Error.WriteLine('ROLLBACK: the verified local commit is retained; after resolving the push error, run git push origin main.')
    } else {
        [Console]::Error.WriteLine('ROLLBACK: source files and existing non-allowlisted work were preserved; no commit was created.')
    }
    exit 1
}
