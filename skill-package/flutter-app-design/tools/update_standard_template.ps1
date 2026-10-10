[CmdletBinding(SupportsShouldProcess=$true)]
param(
  [Parameter(Mandatory=$true)][string]$Root,
  [string]$SkillRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path,
  [switch]$WhatIfOnly
)
$ErrorActionPreference = 'Stop'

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

$manifestPath = Join-Path $SkillRoot 'standard_template_manifest.json'
if (!(Test-Path $manifestPath)) { throw "Manifest not found: $manifestPath" }
$manifest = Get-Content $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
$receipts = Get-ChildItem -Path $Root -Filter '.flutter-app-design-init.json' -File -Recurse -ErrorAction SilentlyContinue
$updated = @()
foreach ($receiptFile in $receipts) {
  $project = $receiptFile.Directory.FullName
  $receipt = Get-Content $receiptFile.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
  if ($receipt.skillMarker -ne 'flutter-app-design@init-1') { continue }
  if ($receipt.template.id -ne $manifest.template.id) { continue }
  if ($receipt.state -ne 'complete') { continue }
  $copied = 0
  foreach ($entry in $manifest.files) {
    $source = Join-Path $SkillRoot $entry.source
    $target = Join-Path $project $entry.target
    if (!(Test-Path $source)) { throw "Manifest source missing: $source" }
    $same = $false
    if (Test-Path $target) {
      $same = [System.Linq.Enumerable]::SequenceEqual([System.IO.File]::ReadAllBytes($source), [System.IO.File]::ReadAllBytes($target))
    }
    if (!$same) {
      if ($WhatIfOnly -or $WhatIfPreference) { Write-Host "WOULD COPY $($entry.source) -> $target" }
      else {
        $targetParent = Split-Path $target -Parent
        if (!(Test-Path $targetParent)) { New-Item -ItemType Directory -Path $targetParent -Force | Out-Null }
        Copy-Item -Path $source -Destination $target -Force
      }
      $copied++
    }
  }
  $dependencyChanges = 0
  if ($null -ne $manifest.pubspecDependencies) {
    $pubspecPath = Join-Path $project 'pubspec.yaml'
    if (Test-Path $pubspecPath) {
      $plan = Get-PubspecDependencyPlan -Path $pubspecPath -Dependencies $manifest.pubspecDependencies
      foreach ($action in $plan.Actions) {
        if ($WhatIfOnly -or $WhatIfPreference) { Write-Host "WOULD UPDATE PUBSPEC $pubspecPath :: $action" }
        else { Write-Host "UPDATE PUBSPEC $pubspecPath :: $action" }
      }
      if ($plan.Changed -and !$WhatIfOnly -and !$WhatIfPreference) {
        [System.IO.File]::WriteAllText($pubspecPath, $plan.NewText)
        $dependencyChanges = $plan.Changes
      }
    }
    else {
      Write-Host "SKIP PUBSPEC (missing) $pubspecPath"
    }
  }
  if (!$WhatIfOnly -and !$WhatIfPreference) {
    $receipt | Add-Member -NotePropertyName standardTemplateAutoUpdate -NotePropertyValue ([ordered]@{ enabled=$true; manifest='standard_template_manifest.json'; sourceReleaseTag=$manifest.source.releaseTag; updatedAt=(Get-Date).ToUniversalTime().ToString('o'); copiedFiles=$copied }) -Force
    $receipt | ConvertTo-Json -Depth 12 | Set-Content -Path $receiptFile.FullName -Encoding UTF8
  }
  $updated += [pscustomobject]@{ Project=$project; CopiedFiles=$copied; PubspecDependencyChanges=$dependencyChanges }
}
$updated | ConvertTo-Json -Depth 4
