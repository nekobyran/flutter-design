[CmdletBinding(SupportsShouldProcess=$true)]
param(
  [Parameter(Mandatory=$true)][string]$Root,
  [string]$SkillRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path,
  [switch]$WhatIfOnly
)
$ErrorActionPreference = 'Stop'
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
    $targetParent = Split-Path $target -Parent
    if (!(Test-Path $targetParent)) { New-Item -ItemType Directory -Path $targetParent -Force | Out-Null }
    $same = $false
    if (Test-Path $target) {
      $same = [System.Linq.Enumerable]::SequenceEqual([System.IO.File]::ReadAllBytes($source), [System.IO.File]::ReadAllBytes($target))
    }
    if (!$same) {
      if ($WhatIfOnly -or $WhatIfPreference) { Write-Host "WOULD COPY $($entry.source) -> $target" }
      else { Copy-Item -Path $source -Destination $target -Force }
      $copied++
    }
  }
  if (!$WhatIfOnly -and !$WhatIfPreference) {
    $receipt | Add-Member -NotePropertyName standardTemplateAutoUpdate -NotePropertyValue ([ordered]@{ enabled=$true; manifest='standard_template_manifest.json'; sourceReleaseTag=$manifest.source.releaseTag; updatedAt=(Get-Date).ToUniversalTime().ToString('o'); copiedFiles=$copied }) -Force
    $receipt | ConvertTo-Json -Depth 12 | Set-Content -Path $receiptFile.FullName -Encoding UTF8
  }
  $updated += [pscustomobject]@{ Project=$project; CopiedFiles=$copied }
}
$updated | ConvertTo-Json -Depth 4
