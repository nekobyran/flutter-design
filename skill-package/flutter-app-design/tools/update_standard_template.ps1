#requires -Version 7.0
[CmdletBinding(SupportsShouldProcess=$true)]
param(
  [Parameter(Mandatory=$true)][string]$Root,
  [string]$SkillRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path,
  [string]$BaselineTemplateRoot,
  [string]$BaselineReleaseTag,
  [string]$GitHubCli = 'gh',
  [switch]$WhatIfOnly
)
$ErrorActionPreference = 'Stop'
$dryRun = $WhatIfOnly -or $WhatIfPreference

function Get-PubspecDependencyPlan {
  param(
    [Parameter(Mandatory=$true)][string]$Path,
    [Parameter(Mandatory=$true)]$Dependencies
  )
  $raw = [System.IO.File]::ReadAllText($Path)
  $newline = if ($raw.Contains("`r`n")) { "`r`n" } else { "`n" }
  $endsWithNewline = $raw.EndsWith("`n")
  $lines = @($raw -split "`r?`n")
  if ($endsWithNewline -and $lines.Count -gt 0 -and $lines[$lines.Count - 1] -eq '') {
    if ($lines.Count -eq 1) { $lines = @() } else { $lines = @($lines[0..($lines.Count - 2)]) }
  }

  $headerIndex = -1
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^dependencies\s*:\s*(#.*)?$') { $headerIndex = $i; break }
  }
  if ($headerIndex -lt 0) {
    return [pscustomobject]@{ Changed = $false; Changes = 0; NewText = $raw; Actions = @('! top-level dependencies: block not found; pubspec left unchanged') }
  }

  # The dependencies block ends at the next column-zero, non-comment key (for example dev_dependencies:).
  $blockEnd = $lines.Count
  for ($i = $headerIndex + 1; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^[^\s#]') { $blockEnd = $i; break }
  }

  # Insert after the last non-blank line of the block so trailing blank lines stay put.
  $insertIndex = $headerIndex + 1
  for ($i = $blockEnd - 1; $i -gt $headerIndex; $i--) {
    if ($lines[$i].Trim().Length -gt 0) { $insertIndex = $i + 1; break }
  }

  $indent = '  '
  for ($i = $headerIndex + 1; $i -lt $blockEnd; $i++) {
    $m = [regex]::Match($lines[$i], '^(\s+)\S')
    if ($m.Success) { $indent = $m.Groups[1].Value; break }
  }

  $replacements = @{}
  $insertLines = New-Object System.Collections.Generic.List[string]
  $actions = New-Object System.Collections.Generic.List[string]
  $changes = 0

  foreach ($property in $Dependencies.PSObject.Properties) {
    $name = $property.Name
    $version = [string]$property.Value
    $escaped = [regex]::Escape($name)

    $existingIndex = -1
    for ($i = $headerIndex + 1; $i -lt $blockEnd; $i++) {
      if ($lines[$i] -match ('^\s+' + $escaped + '\s*:')) { $existingIndex = $i; break }
    }

    if ($existingIndex -ge 0) {
      $m = [regex]::Match($lines[$existingIndex], ('^(\s*' + $escaped + '\s*:\s*)(\S+)(\s*(?:#.*)?)$'))
      if (!$m.Success) {
        $actions.Add("! $name present but not a plain version line; left unchanged")
        continue
      }
      $current = $m.Groups[2].Value
      if ($current -eq $version) {
        $actions.Add("= $name $version already present")
        continue
      }
      $replacements[$existingIndex] = $m.Groups[1].Value + $version + $m.Groups[3].Value
      $actions.Add("~ $name $current -> $version")
      $changes++
    }
    else {
      $insertLines.Add($indent + $name + ': ' + $version)
      $actions.Add("+ $name $version")
      $changes++
    }
  }

  if ($changes -eq 0) {
    return [pscustomobject]@{ Changed = $false; Changes = 0; NewText = $raw; Actions = $actions.ToArray() }
  }

  $newLines = New-Object System.Collections.Generic.List[string]
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($i -eq $insertIndex) { foreach ($line in $insertLines) { $newLines.Add($line) } }
    if ($replacements.ContainsKey($i)) { $newLines.Add($replacements[$i]) } else { $newLines.Add($lines[$i]) }
  }
  if ($insertIndex -ge $lines.Count) { foreach ($line in $insertLines) { $newLines.Add($line) } }

  $newText = ($newLines -join $newline)
  if ($endsWithNewline) { $newText += $newline }
  return [pscustomobject]@{ Changed = $true; Changes = $changes; NewText = $newText; Actions = $actions.ToArray() }
}

function Get-DependencyValues([string]$Path) {
  $values = @{}
  $inBlock = $false
  foreach ($line in [IO.File]::ReadAllLines($Path)) {
    if ($line -match '^dependencies\s*:') { $inBlock = $true; continue }
    if (!$inBlock) { continue }
    if ($line -match '^[^\s#]') { break }
    if ($line -match '^  ([A-Za-z0-9_]+)\s*:\s*(.*?)\s*(?:#.*)?$') {
      $values[$matches[1]] = $matches[2]
    }
  }
  return $values
}

function Get-PreviousTemplate([string]$Project, $Receipt, $Manifest) {
  if ($BaselineTemplateRoot) { return (Resolve-Path -LiteralPath $BaselineTemplateRoot).Path }
  $tag = $BaselineReleaseTag
  if (!$tag) { $tag = $Receipt.standardTemplateAutoUpdate.sourceReleaseTag }
  if (!$tag) { $tag = $Receipt.template.sourceReleaseTag }
  if (!$tag -or $dryRun) { return $null }
  $cache = Join-Path $Project "build/template-update-baseline/$tag"
  $metadata = @(Get-ChildItem -LiteralPath $cache -Filter '.flutter-app-design-template.json' -Recurse -File -ErrorAction SilentlyContinue)
  if ($metadata.Count -eq 1) { return $metadata[0].Directory.FullName }
  New-Item -ItemType Directory -Path $cache -Force | Out-Null
  $repository = ([uri]$Manifest.source.repository).AbsolutePath.Trim('/')
  & $GitHubCli release download $tag --repo $repository --pattern 'flutter-app-design-standard-template-*.zip' --dir $cache --clobber
  if ($LASTEXITCODE -ne 0) { throw "Could not obtain baseline release $tag through GitHub CLI." }
  $archives = @(Get-ChildItem -LiteralPath $cache -Filter 'flutter-app-design-standard-template-*.zip' -File)
  if ($archives.Count -ne 1) { throw "Release $tag must provide one standard template archive." }
  Expand-Archive -LiteralPath $archives[0].FullName -DestinationPath $cache -Force
  $metadata = @(Get-ChildItem -LiteralPath $cache -Filter '.flutter-app-design-template.json' -Recurse -File)
  if ($metadata.Count -ne 1) { throw "Release $tag does not identify one template root." }
  return $metadata[0].Directory.FullName
}

function Read-BaselineState([string]$Path, $Manifest) {
  $metadata = Get-Content -LiteralPath (Join-Path $Path '.flutter-app-design-template.json') -Raw | ConvertFrom-Json -AsHashtable
  if ($metadata.template.id -ne $Manifest.template.id) { throw 'Baseline template identity does not match.' }
  $oldManifest = Get-Content -LiteralPath (Join-Path $Path 'standard_template_manifest.json') -Raw | ConvertFrom-Json -AsHashtable
  $files = @{}
  foreach ($entry in $oldManifest.files) {
    $old = Join-Path $Path $entry.target
    $files[$entry.target] = @{
      state = 'owned'
      content = [Convert]::ToBase64String([IO.File]::ReadAllBytes($old))
    }
  }
  $dependencies = @{}
  foreach ($name in $oldManifest.pubspecDependencies.Keys) {
    $dependencies[$name] = @{state='owned'; version=$oldManifest.pubspecDependencies[$name]}
  }
  return @{
    schemaVersion=1; templateId=$Manifest.template.id
    templateVersion=$metadata.template.version
    sourceReleaseTag=$metadata.standardTemplateAutoUpdate.sourceReleaseTag
    files=$files; dependencies=$dependencies
  }
}

$manifest = Get-Content -LiteralPath (Join-Path $SkillRoot 'standard_template_manifest.json') -Raw | ConvertFrom-Json -AsHashtable
$results = @()
$receipts = @(Get-ChildItem -LiteralPath $Root -Filter '.flutter-app-design-init.json' -File -Recurse)
foreach ($receiptFile in $receipts) {
  # Build caches can contain test/old templates; they are not active projects.
  $relative = [IO.Path]::GetRelativePath((Resolve-Path -LiteralPath $Root).Path, $receiptFile.FullName)
  if ($relative -match '(^|[\\/])(build|\.dart_tool)([\\/]|$)') { continue }
  $receipt = Get-Content -LiteralPath $receiptFile.FullName -Raw | ConvertFrom-Json -AsHashtable
  if ($receipt.skillMarker -ne 'flutter-app-design@init-1' -or $receipt.state -ne 'complete' -or $receipt.template.id -ne $manifest.template.id) { continue }
  if ($receipt.schemaVersion -ne 1 -or !$receipt.projectIdentityMaterialized -or $receipt.completedChecks.Count -eq 0 -or $receipt.platforms.Count -eq 0) { continue }
  if ($receipt.platforms -contains 'android' -and !$receipt.androidReleaseSigningMaterialized) { continue }
  $project = $receiptFile.Directory.FullName
  $statePath = Join-Path $project '.flutter-app-design-template-ownership.json'
  if (Test-Path -LiteralPath $statePath) {
    $state = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json -AsHashtable
    if ($state.schemaVersion -ne 1 -or $state.templateId -ne $manifest.template.id) { throw "Invalid ownership state: $statePath" }
  } else {
    $baseline = Get-PreviousTemplate $project $receipt $manifest
    if (!$baseline) {
      $results += [pscustomobject]@{Project=$project; NeedsBaseline=$true; CopiedFiles=0; ForkedFiles=@(); PubspecDependencyChanges=0}
      continue
    }
    $state = Read-BaselineState $baseline $manifest
  }
  $copied = 0
  $forks = @()
  foreach ($entry in $manifest.files) {
    $source = Join-Path $SkillRoot $entry.source
    $target = Join-Path $project $entry.target
    $upstream = [Convert]::ToBase64String([IO.File]::ReadAllBytes($source))
    $previous = $state.files[$entry.target]
    $exists = Test-Path -LiteralPath $target
    $current = if ($exists) { [Convert]::ToBase64String([IO.File]::ReadAllBytes($target)) } else { $null }
    if ($exists -and $current -ceq $upstream) {
      $state.files[$entry.target] = @{state='owned'; content=$upstream}
      continue
    }
    $canUpdate = (!$exists -and !$previous) -or ($exists -and $previous.state -eq 'owned' -and $current -ceq $previous.content)
    if (!$canUpdate) {
      $forks += $entry.target
      if (!$previous) { $previous = @{content=$upstream} }
      $previous.state = 'fork'
      $state.files[$entry.target] = $previous
      Write-Host "PRESERVE FORK $($entry.target)"
      continue
    }
    if ($dryRun) { Write-Host "WOULD UPDATE $($entry.target)" }
    elseif (!$PSCmdlet.ShouldProcess($target, 'Update owned standard template file')) { continue }
    else {
      $parent = Split-Path -Parent $target
      New-Item -ItemType Directory -Path $parent -Force | Out-Null
      Copy-Item -LiteralPath $source -Destination $target -Force
    }
    $copied++
    $state.files[$entry.target] = @{state='owned'; content=$upstream}
  }
  $dependencyChanges = 0
  $dependencyForks = @()
  $pubspec = Join-Path $project 'pubspec.yaml'
  if (Test-Path -LiteralPath $pubspec) {
    $currentDeps = Get-DependencyValues $pubspec
    $ownedDeps = @{}
    foreach ($name in $manifest.pubspecDependencies.Keys) {
      $upstreamVersion = $manifest.pubspecDependencies[$name]
      $previous = $state.dependencies[$name]
      if ($currentDeps.ContainsKey($name) -and $currentDeps[$name] -ceq $upstreamVersion) {
        $state.dependencies[$name] = @{state='owned'; version=$upstreamVersion}
      } elseif (!$currentDeps.ContainsKey($name) -and !$previous -or $currentDeps.ContainsKey($name) -and $previous.state -eq 'owned' -and $currentDeps[$name] -ceq $previous.version) {
        $ownedDeps[$name] = $upstreamVersion
        $state.dependencies[$name] = @{state='owned'; version=$upstreamVersion}
      } else {
        $dependencyForks += $name
        if (!$previous) { $previous = @{version=$upstreamVersion} }
        $previous.state = 'fork'
        $state.dependencies[$name] = $previous
        Write-Host "PRESERVE DEPENDENCY OVERRIDE $name"
      }
    }
    $plan = Get-PubspecDependencyPlan -Path $pubspec -Dependencies ([pscustomobject]$ownedDeps)
    $dependencyChanges = $plan.Changes
    if ($plan.Changed -and !$dryRun -and $PSCmdlet.ShouldProcess($pubspec, 'Update owned template dependencies')) {
      [IO.File]::WriteAllText($pubspec, $plan.NewText)
    }
  }
  if (!$dryRun) {
    $state.templateVersion = $manifest.template.version
    $state.sourceReleaseTag = $manifest.source.releaseTag
    [IO.File]::WriteAllText($statePath, ($state | ConvertTo-Json -Depth 16))
    if ($forks.Count -eq 0 -and $dependencyForks.Count -eq 0) { $receipt.template.version = $manifest.template.version }
    $receipt.standardTemplateAutoUpdate = @{
      enabled=$true; manifest='standard_template_manifest.json'
      sourceReleaseTag=$manifest.source.releaseTag
      updatedAt=(Get-Date).ToUniversalTime().ToString('o')
      copiedFiles=$copied; forkedFiles=$forks; dependencyOverrides=$dependencyForks
      ownership='.flutter-app-design-template-ownership.json'
    }
    [IO.File]::WriteAllText($receiptFile.FullName, ($receipt | ConvertTo-Json -Depth 16))
  }
  $results += [pscustomobject]@{
    Project=$project; NeedsBaseline=$false; CopiedFiles=$copied
    ForkedFiles=$forks; DependencyOverrides=$dependencyForks
    PubspecDependencyChanges=$dependencyChanges; DryRun=[bool]$dryRun
  }
}
ConvertTo-Json -InputObject @($results) -Depth 8
