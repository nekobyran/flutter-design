[CmdletBinding()]
param(
    [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot),
    [switch]$Sync
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$templateRelative = 'skill-package/flutter-app-design/templates/initialized_blank_flutter'
$templateRoot = Join-Path $ProjectRoot $templateRelative
$archivePath = "$templateRoot.zip"
$prefix = ($templateRelative -replace '\\', '/') + '/'

$tracked = @(
    & git -C $ProjectRoot ls-files -- $templateRelative
)
if ($LASTEXITCODE -ne 0) {
    throw "git ls-files failed with exit code $LASTEXITCODE"
}
if ($tracked.Count -eq 0) {
    throw "No tracked blank-template files were found under $templateRelative"
}

$files = @(
    foreach ($path in $tracked) {
        if (-not $path.StartsWith($prefix, [System.StringComparison]::Ordinal)) {
            continue
        }
        $relative = $path.Substring($prefix.Length)
        if ([string]::IsNullOrWhiteSpace($relative)) { continue }
        [pscustomobject]@{
            Relative = $relative
            Source = Join-Path $ProjectRoot ($path -replace '/', [IO.Path]::DirectorySeparatorChar)
        }
    }
)

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

if ($Sync) {
    if (Test-Path -LiteralPath $archivePath) {
        Remove-Item -LiteralPath $archivePath -Force
    }
    $archive = [IO.Compression.ZipFile]::Open(
        $archivePath,
        [IO.Compression.ZipArchiveMode]::Create
    )
    try {
        foreach ($file in $files | Sort-Object Relative) {
            $entry = $archive.CreateEntry(
                ($file.Relative -replace '\\', '/'),
                [IO.Compression.CompressionLevel]::Optimal
            )
            $entry.LastWriteTime = [DateTimeOffset]::new(1980, 1, 1, 0, 0, 0, [TimeSpan]::Zero)
            $input = [IO.File]::OpenRead($file.Source)
            $output = $entry.Open()
            try {
                $input.CopyTo($output)
            }
            finally {
                $output.Dispose()
                $input.Dispose()
            }
        }
    }
    finally {
        $archive.Dispose()
    }
    Write-Output "TEMPLATE_ARCHIVE_SYNCED=$archivePath"
}

if (-not (Test-Path -LiteralPath $archivePath -PathType Leaf)) {
    throw "Template archive is missing: $archivePath"
}

$expected = @{}
foreach ($file in $files) {
    $expected[$file.Relative -replace '\\', '/'] = $file.Source
}

$archive = [IO.Compression.ZipFile]::OpenRead($archivePath)
try {
    $actual = @{}
    foreach ($entry in $archive.Entries) {
        if ([string]::IsNullOrEmpty($entry.Name)) { continue }
        $actual[$entry.FullName] = $entry
    }

    $missing = @($expected.Keys | Where-Object { -not $actual.ContainsKey($_) })
    $extra = @($actual.Keys | Where-Object { -not $expected.ContainsKey($_) })
    if ($missing.Count -gt 0 -or $extra.Count -gt 0) {
        throw "Template archive entry mismatch. Missing=[$($missing -join ', ')] Extra=[$($extra -join ', ')]"
    }

    foreach ($relative in $expected.Keys) {
        $sourceBytes = [IO.File]::ReadAllBytes($expected[$relative])
        $stream = $actual[$relative].Open()
        $buffer = [IO.MemoryStream]::new()
        try {
            $stream.CopyTo($buffer)
            $archiveBytes = $buffer.ToArray()
        }
        finally {
            $buffer.Dispose()
            $stream.Dispose()
        }

        if ($sourceBytes.Length -ne $archiveBytes.Length) {
            throw "Template archive byte length mismatch: $relative"
        }
        $sourceHash = [Convert]::ToHexString(
            [Security.Cryptography.SHA256]::HashData($sourceBytes)
        )
        $archiveHash = [Convert]::ToHexString(
            [Security.Cryptography.SHA256]::HashData($archiveBytes)
        )
        if ($sourceHash -ne $archiveHash) {
            throw "Template archive byte mismatch: $relative"
        }
    }
}
finally {
    $archive.Dispose()
}

Write-Output "TEMPLATE_ARCHIVE_PARITY_PASS files=$($files.Count) archive=$archivePath"
