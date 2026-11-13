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

function Remove-YamlComment([string]$Text) {
  $match = [regex]::Match($Text, '^(?<value>[^#]*?)\s*(?:#.*)?$')
  return $match.Groups['value'].Value.Trim()
}

function Remove-YamlQuote([string]$Text) {
  $value = $Text.Trim()
  $quoted = $value.Length -ge 2 -and (($value.StartsWith("'") -and $value.EndsWith("'")) -or ($value.StartsWith('"') -and $value.EndsWith('"')))
  if ($quoted) { return $value.Substring(1, $value.Length - 2) }
  return $value
}

function Get-YamlTrailingComment([string]$Text) {
  $match = [regex]::Match($Text, '(?<comment>#.*)$')
  if (!$match.Success) { return '' }
  return ' ' + $match.Groups['comment'].Value.TrimEnd()
}

# Manifest dependency values are real YAML values: a hosted version stays a
# plain scalar, a mapping (hosted alternatives such as a path dependency) is
# normalized to its flow form {key: value, ...}. Both written forms compare
# equal, so an already correct dependency is left exactly as it is.
function Get-DependencyValueText {
  param(
    [AllowEmptyString()][string]$Rest,
    [string[]]$ChildLines = @()
  )
  $inline = Remove-YamlComment $Rest
  if ($inline.Length -eq 0) {
    $pairs = New-Object System.Collections.Generic.List[string]
    foreach ($line in $ChildLines) {
      $match = [regex]::Match($line, '^\s+(?<key>[A-Za-z0-9_]+)\s*:\s*(?<value>.*)$')
      if (!$match.Success) { continue }
      $pairs.Add($match.Groups['key'].Value + ': ' + (Remove-YamlQuote (Remove-YamlComment $match.Groups['value'].Value)))
    }
    if ($pairs.Count -eq 0) { return '' }
    return '{' + ($pairs -join ', ') + '}'
  }
  if ($inline.StartsWith('{') -and $inline.EndsWith('}')) {
    $pairs = New-Object System.Collections.Generic.List[string]
    foreach ($part in $inline.Substring(1, $inline.Length - 2).Split(',')) {
      $match = [regex]::Match($part, '^\s*(?<key>[A-Za-z0-9_]+)\s*:\s*(?<value>.*?)\s*$')
      if (!$match.Success) { return $inline }
      $pairs.Add($match.Groups['key'].Value + ': ' + (Remove-YamlQuote $match.Groups['value'].Value))
    }
    if ($pairs.Count -eq 0) { return $inline }
    return '{' + ($pairs -join ', ') + '}'
  }
  return (Remove-YamlQuote $inline)
}

# A mapping value is written as a nested block so the pubspec stays idiomatic.
function Get-DependencyBlockLines {
  param(
    [Parameter(Mandatory=$true)][string]$Indent,
    [Parameter(Mandatory=$true)][string]$Name,
    [Parameter(Mandatory=$true)][AllowEmptyString()][string]$Value,
    [AllowEmptyString()][string]$TrailingComment = ''
  )
  $lines = New-Object System.Collections.Generic.List[string]
  if ($Value.StartsWith('{') -and $Value.EndsWith('}')) {
    $lines.Add($Indent + $Name + ':')
    foreach ($part in $Value.Substring(1, $Value.Length - 2).Split(',')) {
      $match = [regex]::Match($part, '^\s*(?<key>[A-Za-z0-9_]+)\s*:\s*(?<value>.*?)\s*$')
      if (!$match.Success) { continue }
      $lines.Add($Indent + '  ' + $match.Groups['key'].Value + ': ' + $match.Groups['value'].Value)
    }
    return $lines.ToArray()
  }
  $lines.Add($Indent + $Name + ': ' + $Value + $TrailingComment)
  return $lines.ToArray()
}

# Locates the top-level dependencies block and the line range of every entry.
function Get-PubspecDependencies {
  # Not Mandatory: a mandatory string array rejects blank lines, which every
  # real pubspec contains between dependency entries.
  param([string[]]$Lines = @())
  if ($Lines.Count -eq 0) { return $null }
  $headerIndex = -1
  for ($i = 0; $i -lt $Lines.Count; $i++) {
    if ($Lines[$i] -match '^dependencies\s*:\s*(#.*)?$') { $headerIndex = $i; break }
  }
  if ($headerIndex -lt 0) { return $null }

  # The block ends at the next column-zero, non-comment key (for example dev_dependencies:).
  $blockEnd = $Lines.Count
  for ($i = $headerIndex + 1; $i -lt $Lines.Count; $i++) {
    if ($Lines[$i] -match '^[^\s#]') { $blockEnd = $i; break }
  }

  $entries = New-Object System.Collections.Generic.List[object]
  $indent = $null
  $current = $null
  $contentEnd = $headerIndex
  for ($i = $headerIndex + 1; $i -lt $blockEnd; $i++) {
    $match = [regex]::Match($Lines[$i], '^(?<indent>[ \t]+)(?<key>[A-Za-z0-9_]+)[ \t]*:[ \t]*(?<rest>.*)$')
    $atChildIndent = $match.Success -and ($null -eq $indent -or $match.Groups['indent'].Value.Length -eq $indent.Length)
    if ($atChildIndent) {
      if ($null -eq $indent) { $indent = $match.Groups['indent'].Value }
      if ($null -ne $current) { $current.End = $contentEnd; $entries.Add($current) }
      $current = [pscustomobject]@{ Name = $match.Groups['key'].Value; Start = $i; End = $i; Rest = $match.Groups['rest'].Value.Trim() }
      $contentEnd = $i
      continue
    }
    $trimmed = $Lines[$i].Trim()
    if ($null -ne $current -and $trimmed.Length -gt 0 -and $trimmed[0] -ne '#') { $contentEnd = $i }
  }
  if ($null -ne $current) { $current.End = $contentEnd; $entries.Add($current) }
  return [pscustomobject]@{ Header = $headerIndex; End = $blockEnd; Indent = $indent; Entries = $entries }
}

function Get-PubspecDependencyPlan {
  param(
    [Parameter(Mandatory=$true)][string]$Path,
    [Parameter(Mandatory=$true)]$Dependencies,
    [string[]]$Remove = @()
  )
  $raw = [System.IO.File]::ReadAllText($Path)
  $newline = if ($raw.Contains("`r`n")) { "`r`n" } else { "`n" }
  $endsWithNewline = $raw.EndsWith("`n")
  $lines = @($raw -split "`r?`n")
  if ($endsWithNewline -and $lines.Count -gt 0 -and $lines[$lines.Count - 1] -eq '') {
    if ($lines.Count -eq 1) { $lines = @() } else { $lines = @($lines[0..($lines.Count - 2)]) }
  }

  $block = Get-PubspecDependencies -Lines $lines
  if ($null -eq $block) {
    return [pscustomobject]@{ Changed = $false; Changes = 0; NewText = $raw; Actions = @('! top-level dependencies: block not found; pubspec left unchanged') }
  }

  # Insert after the last non-blank line of the block so trailing blank lines stay put.
  $insertIndex = $block.Header + 1
  for ($i = $block.End - 1; $i -gt $block.Header; $i--) {
    if ($lines[$i].Trim().Length -gt 0) { $insertIndex = $i + 1; break }
  }

  $indent = if ($block.Indent) { $block.Indent } else { '  ' }
  $replacements = @{}
  $consumed = @{}
  $insertLines = New-Object System.Collections.Generic.List[string]
  $actions = New-Object System.Collections.Generic.List[string]
  $changes = 0

  foreach ($property in $Dependencies.PSObject.Properties) {
    $name = $property.Name
    $value = ([string]$property.Value).Trim()
    $entry = $null
    foreach ($candidate in $block.Entries) {
      if ($candidate.Name -ceq $name) { $entry = $candidate; break }
    }

    if ($null -eq $entry) {
      foreach ($line in (Get-DependencyBlockLines -Indent $indent -Name $name -Value $value)) { $insertLines.Add($line) }
      $actions.Add("+ $name $value")
      $changes++
      continue
    }

    $childLines = @()
    if ($entry.End -gt $entry.Start) { $childLines = @($lines[($entry.Start + 1)..$entry.End]) }
    $current = Get-DependencyValueText -Rest $entry.Rest -ChildLines $childLines
    if ($current -ceq $value) {
      $actions.Add("= $name $value already present")
      continue
    }

    $trailingComment = ''
    if ($entry.End -eq $entry.Start) { $trailingComment = Get-YamlTrailingComment $entry.Rest }
    $replacements[$entry.Start] = Get-DependencyBlockLines -Indent $indent -Name $name -Value $value -TrailingComment $trailingComment
    for ($i = $entry.Start + 1; $i -le $entry.End; $i++) { $consumed[$i] = $true }
    $actions.Add("~ $name $current -> $value")
    $changes++
  }

  # An explicitly retired dependency is removed only when the consumer still
  # carries the exact owned baseline value.
  $wanted = @{}
  foreach ($property in $Dependencies.PSObject.Properties) { $wanted[$property.Name] = $true }
  $removed = @{}
  foreach ($name in $Remove) {
    if ($wanted.ContainsKey($name) -or $removed.ContainsKey($name)) { continue }
    $entry = $null
    foreach ($candidate in $block.Entries) {
      if ($candidate.Name -ceq $name) { $entry = $candidate; break }
    }
    if ($null -eq $entry) { continue }
    $childLines = @()
    if ($entry.End -gt $entry.Start) { $childLines = @($lines[($entry.Start + 1)..$entry.End]) }
    $current = Get-DependencyValueText -Rest $entry.Rest -ChildLines $childLines
    for ($i = $entry.Start; $i -le $entry.End; $i++) { $consumed[$i] = $true }
    $removed[$name] = $true
    $actions.Add("- $name $current")
    $changes++
  }

  if ($changes -eq 0) {
    return [pscustomobject]@{ Changed = $false; Changes = 0; NewText = $raw; Actions = $actions.ToArray() }
  }

  $newLines = New-Object System.Collections.Generic.List[string]
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($i -eq $insertIndex) { foreach ($line in $insertLines) { $newLines.Add($line) } }
    if ($consumed.ContainsKey($i)) { continue }
    if ($replacements.ContainsKey($i)) { foreach ($line in $replacements[$i]) { $newLines.Add($line) } }
    else { $newLines.Add($lines[$i]) }
  }
  if ($insertIndex -ge $lines.Count) { foreach ($line in $insertLines) { $newLines.Add($line) } }

  $newText = ($newLines -join $newline)
  if ($endsWithNewline) { $newText += $newline }
  return [pscustomobject]@{ Changed = $true; Changes = $changes; NewText = $newText; Actions = $actions.ToArray() }
}

function Get-DependencyValues([string]$Path) {
  $values = @{}
  $lines = @([IO.File]::ReadAllLines($Path))
  $block = Get-PubspecDependencies -Lines $lines
  if ($null -eq $block) { return $values }
  foreach ($entry in $block.Entries) {
    $childLines = @()
    if ($entry.End -gt $entry.Start) { $childLines = @($lines[($entry.Start + 1)..$entry.End]) }
    $values[$entry.Name] = Get-DependencyValueText -Rest $entry.Rest -ChildLines $childLines
  }
  return $values
}

# Locates the top-level flutter: block and its assets list. Asset registration
# is a path list, so ownership only needs the registered paths.
function Get-PubspecFlutterAssets {
  param([string[]]$Lines = @())
  if ($Lines.Count -eq 0) { return $null }
  $flutterIndex = -1
  for ($i = 0; $i -lt $Lines.Count; $i++) {
    if ($Lines[$i] -match '^flutter\s*:\s*(#.*)?$') { $flutterIndex = $i; break }
  }
  if ($flutterIndex -lt 0) { return $null }

  $flutterEnd = $Lines.Count
  for ($i = $flutterIndex + 1; $i -lt $Lines.Count; $i++) {
    if ($Lines[$i] -match '^[^\s#]') { $flutterEnd = $i; break }
  }

  $childIndent = '  '
  for ($i = $flutterIndex + 1; $i -lt $flutterEnd; $i++) {
    $child = [regex]::Match($Lines[$i], '^(?<indent>[ \t]+)\S')
    if ($child.Success) { $childIndent = $child.Groups['indent'].Value; break }
  }

  $assetsIndex = -1
  $assetsIndent = $null
  for ($i = $flutterIndex + 1; $i -lt $flutterEnd; $i++) {
    $match = [regex]::Match($Lines[$i], '^(?<indent>[ \t]+)assets\s*:\s*(?<rest>.*)$')
    if (!$match.Success) { continue }
    $assetsIndex = $i
    $assetsIndent = $match.Groups['indent'].Value
    break
  }

  $entries = New-Object System.Collections.Generic.List[object]
  if ($assetsIndex -lt 0) {
    return [pscustomobject]@{
      FlutterHeader = $flutterIndex; FlutterEnd = $flutterEnd
      ChildIndent = $childIndent; AssetsHeader = -1
      AssetsIndent = $null; EntryIndent = $null; Entries = $entries
    }
  }

  # The assets block keeps comment and blank lines until a sibling key starts.
  $assetsEnd = $flutterEnd
  for ($i = $assetsIndex + 1; $i -lt $flutterEnd; $i++) {
    $trimmed = $Lines[$i].Trim()
    if ($trimmed.Length -eq 0 -or $trimmed[0] -eq '#') { continue }
    $indent = [regex]::Match($Lines[$i], '^(?<indent>[ \t]*)').Groups['indent'].Value
    if ($indent.Length -le $assetsIndent.Length) { $assetsEnd = $i; break }
  }

  $entryIndent = $null
  for ($i = $assetsIndex + 1; $i -lt $assetsEnd; $i++) {
    $entry = [regex]::Match($Lines[$i], '^(?<indent>[ \t]*)-\s*(?<value>.*)$')
    if (!$entry.Success) { continue }
    if ($entry.Groups['indent'].Value.Length -le $assetsIndent.Length) { continue }
    if ($null -eq $entryIndent) { $entryIndent = $entry.Groups['indent'].Value }
    if ($entry.Groups['indent'].Value.Length -ne $entryIndent.Length) { continue }
    $value = Remove-YamlQuote (Remove-YamlComment $entry.Groups['value'].Value)
    $entries.Add([pscustomobject]@{ Value = $value; Start = $i })
  }
  if ($null -eq $entryIndent) { $entryIndent = $assetsIndent + '  ' }
  return [pscustomobject]@{
    FlutterHeader = $flutterIndex; FlutterEnd = $flutterEnd
    ChildIndent = $childIndent; AssetsHeader = $assetsIndex
    AssetsIndent = $assetsIndent; EntryIndent = $entryIndent
    AssetsEnd = $assetsEnd; Entries = $entries
  }
}

function Get-PubspecAssetValues([string]$Path) {
  $values = @{}
  $lines = @([IO.File]::ReadAllLines($Path))
  $block = Get-PubspecFlutterAssets -Lines $lines
  if ($null -eq $block) { return $values }
  foreach ($entry in $block.Entries) { $values[$entry.Value] = $true }
  return $values
}

function Get-LastContentInsertIndex {
  param(
    [string[]]$Lines = @(),
    [int]$Start = 0,
    [int]$End = 0
  )
  for ($i = $End - 1; $i -ge $Start; $i--) {
    if ($Lines[$i].Trim().Length -gt 0) { return $i + 1 }
  }
  return $Start
}

# Appends only missing owned asset paths. Existing entries, business assets,
# comments and every other flutter setting keep their exact text.
function Get-PubspecAssetPlan {
  param(
    [Parameter(Mandatory=$true)][string]$Path,
    [string[]]$Assets = @()
  )
  $raw = [System.IO.File]::ReadAllText($Path)
  $newline = if ($raw.Contains("`r`n")) { "`r`n" } else { "`n" }
  $endsWithNewline = $raw.EndsWith("`n")
  $lines = @($raw -split "`r?`n")
  if ($endsWithNewline -and $lines.Count -gt 0 -and $lines[$lines.Count - 1] -eq '') {
    if ($lines.Count -eq 1) { $lines = @() } else { $lines = @($lines[0..($lines.Count - 2)]) }
  }

  $block = Get-PubspecFlutterAssets -Lines $lines
  if ($null -eq $block) {
    return [pscustomobject]@{
      Changed = $false; Changes = 0; NewText = $raw
      Actions = @('! top-level flutter: block not found; pubspec left unchanged')
    }
  }

  $registered = @{}
  foreach ($entry in $block.Entries) { $registered[$entry.Value] = $true }
  $missing = New-Object System.Collections.Generic.List[string]
  $actions = New-Object System.Collections.Generic.List[string]
  foreach ($asset in $Assets) {
    $value = Remove-YamlQuote (Remove-YamlComment ([string]$asset).Trim())
    if ($value.Length -eq 0) { continue }
    if ($registered.ContainsKey($value)) {
      $actions.Add("= $value already registered")
      continue
    }
    $missing.Add($value)
    $actions.Add("+ $value")
  }
  if ($missing.Count -eq 0) {
    return [pscustomobject]@{ Changed = $false; Changes = 0; NewText = $raw; Actions = $actions.ToArray() }
  }

  $insertLines = New-Object System.Collections.Generic.List[string]
  if ($block.AssetsHeader -ge 0) {
    $insertIndex = Get-LastContentInsertIndex -Lines $lines -Start ($block.AssetsHeader + 1) -End $block.AssetsEnd
    foreach ($value in $missing) { $insertLines.Add($block.EntryIndent + '- ' + $value) }
  } else {
    $insertIndex = Get-LastContentInsertIndex -Lines $lines -Start ($block.FlutterHeader + 1) -End $block.FlutterEnd
    $insertLines.Add($block.ChildIndent + 'assets:')
    foreach ($value in $missing) { $insertLines.Add($block.ChildIndent + '  - ' + $value) }
  }

  $newLines = New-Object System.Collections.Generic.List[string]
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($i -eq $insertIndex) { foreach ($line in $insertLines) { $newLines.Add($line) } }
    $newLines.Add($lines[$i])
  }
  if ($insertIndex -ge $lines.Count) { foreach ($line in $insertLines) { $newLines.Add($line) } }

  $newText = ($newLines -join $newline)
  if ($endsWithNewline) { $newText += $newline }
  return [pscustomobject]@{ Changed = $true; Changes = $missing.Count; NewText = $newText; Actions = $actions.ToArray() }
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
  $assets = @{}
  if ($oldManifest.ContainsKey('pubspecAssets')) {
    foreach ($asset in @($oldManifest.pubspecAssets)) {
      $value = ([string]$asset).Trim()
      if ($value.Length -gt 0) { $assets[$value] = @{state='owned'} }
    }
  }
  return @{
    schemaVersion=1; templateId=$Manifest.template.id
    templateVersion=$metadata.template.version
    sourceReleaseTag=$metadata.standardTemplateAutoUpdate.sourceReleaseTag
    files=$files; dependencies=$dependencies; assets=$assets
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
      $results += [pscustomobject]@{Project=$project; NeedsBaseline=$true; CopiedFiles=0; ForkedFiles=@(); PubspecDependencyChanges=0; PubspecAssetChanges=0; AssetOverrides=@(); AssetsSchemaMigrated=$false}
      continue
    }
    $state = Read-BaselineState $baseline $manifest
  }
  # Ownership written before asset registration had no assets map. Adopting an
  # empty map migrates that state explicitly: already registered paths become
  # owned and every new manifest asset is appended once.
  $assetsSchemaMigrated = $false
  if (!$state.ContainsKey('assets') -or $null -eq $state.assets) {
    $state.assets = @{}
    $assetsSchemaMigrated = $true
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
  $removedDeps = New-Object System.Collections.Generic.List[string]
  $pubspec = Join-Path $project 'pubspec.yaml'
  if (Test-Path -LiteralPath $pubspec) {
    $currentDeps = Get-DependencyValues $pubspec
    $ownedDeps = @{}
    foreach ($name in $manifest.pubspecDependencies.Keys) {
      $upstreamVersion = $manifest.pubspecDependencies[$name]
      $previous = $state.dependencies[$name]
      $present = $currentDeps.ContainsKey($name)
      # PowerShell gives -and and -or equal precedence, so every clause is grouped explicitly.
      $matchesUpstream = $present -and $currentDeps[$name] -ceq $upstreamVersion
      $carriedOwned = $present -and ($null -ne $previous) -and $previous.state -eq 'owned' -and $currentDeps[$name] -ceq $previous.version
      if ($matchesUpstream) {
        $state.dependencies[$name] = @{state='owned'; version=$upstreamVersion}
      } elseif ((!$present -and ($null -eq $previous)) -or $carriedOwned) {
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
    # Only dependencies the new manifest explicitly retires are candidates for
    # removal; unknown old entries stay untouched (and are not reported as
    # overrides) because a local template may still manage them.
    $retired = @{}
    if ($manifest.ContainsKey('retiredPubspecDependencies')) {
      foreach ($name in @($manifest.retiredPubspecDependencies)) {
        $value = ([string]$name).Trim()
        if ($value.Length -gt 0) { $retired[$value] = $true }
      }
    }
    if ($retired.Count -gt 0 -and $null -ne $state.dependencies) {
      foreach ($name in @($state.dependencies.Keys)) {
        if (!$retired.ContainsKey($name) -or $manifest.pubspecDependencies.ContainsKey($name)) { continue }
        $previous = $state.dependencies[$name]
        $present = $currentDeps.ContainsKey($name)
        if (!$present) { continue }
        $unchangedOwned = $present -and ($null -ne $previous) -and $previous.state -eq 'owned' -and $currentDeps[$name] -ceq $previous.version
        if ($unchangedOwned) {
          $removedDeps.Add($name)
          $state.dependencies.Remove($name)
          continue
        }
        if ($null -ne $previous) { $previous.state = 'fork'; $state.dependencies[$name] = $previous }
        $dependencyForks += $name
        Write-Host "PRESERVE DEPENDENCY OVERRIDE $name"
      }
    }
    $plan = Get-PubspecDependencyPlan -Path $pubspec -Dependencies ([pscustomobject]$ownedDeps) -Remove $removedDeps.ToArray()
    $dependencyChanges = $plan.Changes
    if ($plan.Changed -and !$dryRun -and $PSCmdlet.ShouldProcess($pubspec, 'Update owned template dependencies')) {
      [IO.File]::WriteAllText($pubspec, $plan.NewText)
    }
  }
  $assetChanges = 0
  $assetForks = @()
  $manifestAssets = New-Object System.Collections.Generic.List[string]
  if ($manifest.ContainsKey('pubspecAssets')) {
    foreach ($asset in @($manifest.pubspecAssets)) {
      $value = ([string]$asset).Trim()
      if ($value.Length -gt 0) { $manifestAssets.Add($value) }
    }
  }
  $hasFlutterBlock = (Test-Path -LiteralPath $pubspec) -and
    ($null -ne (Get-PubspecFlutterAssets -Lines @([IO.File]::ReadAllLines($pubspec))))
  if ($manifestAssets.Count -gt 0 -and $hasFlutterBlock) {
    $registeredAssets = Get-PubspecAssetValues $pubspec
    $ownedAssets = New-Object System.Collections.Generic.List[string]
    foreach ($asset in $manifestAssets) {
      $previous = $state.assets[$asset]
      if ($registeredAssets.ContainsKey($asset)) {
        $state.assets[$asset] = @{state='owned'}
      } elseif ($null -eq $previous) {
        # New standard asset: register it once and keep every consumer entry.
        $ownedAssets.Add($asset)
        $state.assets[$asset] = @{state='owned'}
      } else {
        # An owned registration removed locally stays removed.
        $assetForks += $asset
        $state.assets[$asset] = @{state='fork'}
        Write-Host "PRESERVE ASSET REGISTRATION $asset"
      }
    }
    $assetPlan = Get-PubspecAssetPlan -Path $pubspec -Assets $ownedAssets.ToArray()
    $assetChanges = $assetPlan.Changes
    if ($assetPlan.Changed -and !$dryRun -and $PSCmdlet.ShouldProcess($pubspec, 'Register owned template assets')) {
      [IO.File]::WriteAllText($pubspec, $assetPlan.NewText)
    }
  }
  if (!$dryRun) {
    $state.templateVersion = $manifest.template.version
    $state.sourceReleaseTag = $manifest.source.releaseTag
    [IO.File]::WriteAllText($statePath, ($state | ConvertTo-Json -Depth 16))
    if ($forks.Count -eq 0 -and $dependencyForks.Count -eq 0 -and $assetForks.Count -eq 0) { $receipt.template.version = $manifest.template.version }
    $receipt.standardTemplateAutoUpdate = @{
      enabled=$true; manifest='standard_template_manifest.json'
      sourceReleaseTag=$manifest.source.releaseTag
      updatedAt=(Get-Date).ToUniversalTime().ToString('o')
      copiedFiles=$copied; forkedFiles=$forks; dependencyOverrides=$dependencyForks
      registeredAssets=$assetChanges; assetOverrides=$assetForks
      ownership='.flutter-app-design-template-ownership.json'
    }
    [IO.File]::WriteAllText($receiptFile.FullName, ($receipt | ConvertTo-Json -Depth 16))
  }
  $results += [pscustomobject]@{
    Project=$project; NeedsBaseline=$false; CopiedFiles=$copied
    ForkedFiles=$forks; DependencyOverrides=$dependencyForks
    RemovedDependencies=$removedDeps.ToArray()
    PubspecDependencyChanges=$dependencyChanges
    PubspecAssetChanges=$assetChanges; AssetOverrides=$assetForks
    AssetsSchemaMigrated=$assetsSchemaMigrated; DryRun=[bool]$dryRun
  }
}
ConvertTo-Json -InputObject @($results) -Depth 8
