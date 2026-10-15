#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$fixture = Join-Path $root ".tmp/windows-archive-fixture-$([guid]::NewGuid().ToString('n'))"
$runner = Join-Path $fixture 'runner'
$web = Join-Path $fixture 'web'
$zip = Join-Path $fixture 'portable.zip'
New-Item -ItemType Directory -Path "$runner/data", "$runner/web", "$web/assets" -Force | Out-Null
[IO.File]::WriteAllBytes("$runner/flutter_design.exe", [byte[]](0, 1, 128, 255))
[IO.File]::WriteAllText("$runner/data/native.bin", 'native-assets')
[IO.File]::WriteAllText("$runner/web/stale.js", 'old-staged-web')
[IO.File]::WriteAllText("$web/index.html", 'web-index')
[IO.File]::WriteAllText("$web/flutter_bootstrap.js", 'bootstrap')
[IO.File]::WriteAllText("$web/main.dart.wasm", 'wasm')
[IO.File]::WriteAllText("$web/main.dart.mjs", 'module')
[IO.File]::WriteAllText("$web/assets/.hidden", 'hidden-web-asset')

& "$PSScriptRoot/New-WindowsReleaseArchive.ps1" -WindowsReleasePath $runner -WebBuildPath $web -DestinationPath $zip | Out-Null
# A second invocation must replace the archive rather than reuse old entries.
[IO.File]::WriteAllText("$web/index.html", 'updated-index')
[IO.File]::Delete("$web/main.dart.mjs")
& "$PSScriptRoot/New-WindowsReleaseArchive.ps1" -WindowsReleasePath $runner -WebBuildPath $web -DestinationPath $zip | Out-Null
$archive = [IO.Compression.ZipFile]::OpenRead($zip)
try {
    $names = @($archive.Entries.FullName | Sort-Object)
    $expected = @('data/native.bin', 'flutter_design.exe', 'web/assets/.hidden', 'web/flutter_bootstrap.js', 'web/index.html', 'web/main.dart.wasm')
    if (($names -join '|') -ne ($expected -join '|')) { throw "Unexpected archive entries: $($names -join ', ')" }
    foreach ($entry in $archive.Entries) {
        $source = if ($entry.FullName.StartsWith('web/')) { Join-Path $web $entry.FullName.Substring(4) } else { Join-Path $runner $entry.FullName }
        $stream = $entry.Open()
        $bytes = [IO.MemoryStream]::new()
        try { $stream.CopyTo($bytes) } finally { $stream.Dispose() }
        try {
            if (-not [Collections.StructuralComparisons]::StructuralEqualityComparer.Equals($bytes.ToArray(), [IO.File]::ReadAllBytes($source))) {
                throw "Entry bytes differ: $($entry.FullName)"
            }
        } finally { $bytes.Dispose() }
    }
} finally { $archive.Dispose() }

[IO.File]::Delete("$web/index.html")
$missingRejected = $false
try {
    & "$PSScriptRoot/New-WindowsReleaseArchive.ps1" -WindowsReleasePath $runner -WebBuildPath $web -DestinationPath $zip | Out-Null
} catch { $missingRejected = $_.Exception.Message.StartsWith('Required release file is missing:') }
if (-not $missingRejected) { throw 'Missing Web index was not rejected.' }
[pscustomobject]@{ ok = $true; verifiedEntries = $names.Count; replacementVerified = $true; missingWebRejected = $true; fixture = $fixture } | ConvertTo-Json -Compress
