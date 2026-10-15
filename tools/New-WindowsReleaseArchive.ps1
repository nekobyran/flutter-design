#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$WindowsReleasePath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'build/windows/x64/runner/Release'),
    [string]$WebBuildPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'build/web'),
    [Parameter(Mandatory)][string]$DestinationPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$runner = (Resolve-Path -LiteralPath $WindowsReleasePath).Path
$web = (Resolve-Path -LiteralPath $WebBuildPath).Path
foreach ($required in @(
    (Join-Path $runner 'flutter_design.exe'),
    (Join-Path $web 'index.html'),
    (Join-Path $web 'flutter_bootstrap.js')
)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required release file is missing: $required"
    }
}

$destination = [IO.Path]::GetFullPath($DestinationPath)
[IO.Directory]::CreateDirectory((Split-Path -Parent $destination)) | Out-Null
$pending = "$destination.$([guid]::NewGuid().ToString('n')).pending"
$archive = [IO.Compression.ZipFile]::Open($pending, [IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($source in @(
        @{ Root = $runner; Prefix = '' },
        @{ Root = $web; Prefix = 'web/' }
    )) {
        foreach ($file in Get-ChildItem -LiteralPath $source.Root -Recurse -File -Force) {
            $relative = [IO.Path]::GetRelativePath($source.Root, $file.FullName).Replace('\', '/')
            # The supplied Web build is authoritative, including when the runner
            # output still contains an older staged Web directory.
            if ($source.Prefix -eq '' -and $relative.StartsWith('web/', [StringComparison]::OrdinalIgnoreCase)) { continue }
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $archive, $file.FullName, "$($source.Prefix)$relative", [IO.Compression.CompressionLevel]::Optimal
            ) | Out-Null
        }
    }
} finally {
    $archive.Dispose()
}
[IO.File]::Move($pending, $destination, $true)
Get-Item -LiteralPath $destination | Select-Object FullName, Length
