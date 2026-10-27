#requires -Version 7.0
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$skill = Join-Path $root 'skill-package/flutter-app-design'
$template = Join-Path $skill 'templates/initialized_blank_flutter'
$manifest = Get-Content (Join-Path $skill 'standard_template_manifest.json') -Raw | ConvertFrom-Json -AsHashtable
$excludedSegments = @('.dart_tool', '.cache', 'build', 'ephemeral', '.plugin_symlinks')
$excludedNames = @('.flutter-plugins-dependencies')
$excludedRelativePaths = @('android/local.properties')

function Test-ForbiddenArchiveEntry([string]$Relative) {
  foreach ($segment in $Relative.Split('/')) {
    if ($excludedSegments -contains $segment) { return $true }
  }
  if ($excludedNames -contains (Split-Path -Leaf $Relative)) { return $true }
  if ($excludedRelativePaths -contains $Relative) { return $true }
  return $false
}

$state = @{
  schemaVersion=1; templateId=$manifest.template.id
  templateVersion=$manifest.template.version
  sourceReleaseTag=$manifest.source.releaseTag
  files=@{}; dependencies=@{}; assets=@{}
}
foreach ($entry in $manifest.files) {
  $source = Join-Path $skill $entry.source
  $target = Join-Path $template $entry.target
  New-Item -ItemType Directory -Path (Split-Path -Parent $target) -Force | Out-Null
  Copy-Item -LiteralPath $source -Destination $target -Force
  $state.files[$entry.target] = @{state='owned';content=[Convert]::ToBase64String([IO.File]::ReadAllBytes($source))}
}
foreach ($name in $manifest.pubspecDependencies.Keys) {
  $state.dependencies[$name] = @{state='owned';version=$manifest.pubspecDependencies[$name]}
}
if ($manifest.ContainsKey('pubspecAssets')) {
  foreach ($asset in @($manifest.pubspecAssets)) {
    $value = ([string]$asset).Trim()
    if ($value.Length -gt 0) { $state.assets[$value] = @{state='owned'} }
  }
}
Copy-Item -LiteralPath (Join-Path $skill 'standard_template_manifest.json') -Destination (Join-Path $template 'standard_template_manifest.json') -Force
$templateMetadataPath = Join-Path $template '.flutter-app-design-template.json'
$templateMetadata = Get-Content -LiteralPath $templateMetadataPath -Raw | ConvertFrom-Json -AsHashtable
$templateMetadata.template.version = $manifest.template.version
$templateMetadata.standardTemplateAutoUpdate.sourceReleaseTag = $manifest.source.releaseTag
[IO.File]::WriteAllText($templateMetadataPath, ($templateMetadata | ConvertTo-Json -Depth 12), [Text.UTF8Encoding]::new($false))
[IO.File]::WriteAllText((Join-Path $template '.flutter-app-design-template-ownership.json'), ($state | ConvertTo-Json -Depth 16))
$zipPath = Join-Path $skill 'templates/initialized_blank_flutter.zip'
$newZip = Join-Path $root '.tmp/initialized-blank-final.zip'
New-Item -ItemType Directory -Path (Split-Path -Parent $newZip) -Force | Out-Null
if (Test-Path -LiteralPath $newZip) { Remove-Item -LiteralPath $newZip -Force }
Add-Type -AssemblyName System.IO.Compression.FileSystem

# Pack the template from its real files only: generated caches and SDK plugin
# symlink targets are never archived, and reparse points are never followed.
$templateRoot = (Resolve-Path -LiteralPath $template).Path
$packed = [ordered]@{}
foreach ($file in Get-ChildItem -LiteralPath $templateRoot -Recurse -File -Force) {
  if ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
  $relative = $file.FullName.Substring($templateRoot.Length + 1).Replace('\', '/')
  if (Test-ForbiddenArchiveEntry $relative) { continue }
  $packed[$relative] = $file.FullName
}
if ($packed.Count -eq 0) { throw 'no template files to archive' }

$archive = [IO.Compression.ZipFile]::Open($newZip, 'Create')
try {
  foreach ($relative in $packed.Keys) {
    [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
      $archive, $packed[$relative], $relative, [IO.Compression.CompressionLevel]::Optimal)
  }
} finally {
  $archive.Dispose()
}

$entryCount = 0
$contentDrift = 0
$forbiddenEntries = 0
$verification = [IO.Compression.ZipFile]::OpenRead($newZip)
try {
  foreach ($entry in $verification.Entries) {
    if ($entry.FullName.EndsWith('/')) { continue }
    $entryCount++
    if (Test-ForbiddenArchiveEntry $entry.FullName) {
      $forbiddenEntries++
      continue
    }
    if (-not $packed.Contains($entry.FullName)) {
      $contentDrift++
      continue
    }
    $stream = $entry.Open()
    try {
      $memory = New-Object System.IO.MemoryStream
      $stream.CopyTo($memory)
      $archived = $memory.ToArray()
      $memory.Dispose()
    } finally {
      $stream.Dispose()
    }
    $onDisk = [IO.File]::ReadAllBytes($packed[$entry.FullName])
    if ($archived.Length -ne $onDisk.Length) { $contentDrift++; continue }
    for ($i = 0; $i -lt $archived.Length; $i++) {
      if ($archived[$i] -ne $onDisk[$i]) { $contentDrift++; break }
    }
  }
} finally {
  $verification.Dispose()
}
if ($forbiddenEntries -ne 0) { throw "archive contains $forbiddenEntries forbidden entr$(if ($forbiddenEntries -eq 1) { 'y' } else { 'ies' })" }
if ($contentDrift -ne 0) { throw "archive content drift for $contentDrift entries" }
if ($entryCount -ne $packed.Count) { throw "archive entry count $entryCount != filtered template files $($packed.Count)" }

$reachable = $packed.Count
try {
  $reachable = @(Get-ChildItem -LiteralPath $templateRoot -Recurse -File -Force -FollowSymlink -ErrorAction SilentlyContinue).Count
} catch {
  $reachable = $packed.Count
}
$excludedEntries = [Math]::Max(0, $reachable - $packed.Count)

Copy-Item -LiteralPath $newZip -Destination $zipPath -Force
Write-Output "STANDARD_TEMPLATE_SYNC_PASS=version$($manifest.template.version); files=$($manifest.files.Count); ownership=content-baseline; zip_entries=$entryCount; zip_excluded=$excludedEntries; zip_drift=$contentDrift; zip_forbidden=$forbiddenEntries"
