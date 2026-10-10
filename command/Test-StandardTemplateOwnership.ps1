#requires -Version 7.0
$ErrorActionPreference = 'Stop'
$workspace = Split-Path -Parent $PSScriptRoot
$fixture = Join-Path $workspace ('.tmp/template-ownership-test-' + [guid]::NewGuid().ToString('n'))
$skill = Join-Path $fixture 'skill'
$baseline = Join-Path $fixture 'baseline'
$project = Join-Path $fixture 'project'
New-Item -ItemType Directory -Path $skill,$baseline,$project -Force | Out-Null
function Write-Fixture([string]$Path, [string]$Text) {
  New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
  [IO.File]::WriteAllText($Path, $Text)
}
function Assert-Equal($Actual, $Expected, [string]$Description) {
  if ($Actual -cne $Expected) { throw "FAILED: $Description" }
  Write-Output "PASS: $Description"
}
$oldManifest = @{
  template=@{id='initialized-blank-flutter';version=22}
  pubspecDependencies=@{liquid_glass_widgets='1.10.0';cupertino_icons='1.0.8'}
  files=@(
    @{source='assets/shared.dart';target='lib/shared.dart'},
    @{source='assets/native.cpp';target='windows/runner/native.cpp'},
    @{source='assets/deleted.dart';target='lib/deleted.dart'}
  )
}
Write-Fixture (Join-Path $baseline '.flutter-app-design-template.json') (@{template=$oldManifest.template;standardTemplateAutoUpdate=@{sourceReleaseTag='v1.3.4'}} | ConvertTo-Json -Depth 8)
Write-Fixture (Join-Path $baseline 'standard_template_manifest.json') ($oldManifest | ConvertTo-Json -Depth 8)
Write-Fixture (Join-Path $baseline 'lib/shared.dart') 'old shared'
Write-Fixture (Join-Path $baseline 'windows/runner/native.cpp') 'old runner'
Write-Fixture (Join-Path $baseline 'lib/deleted.dart') 'old removed locally'
Write-Fixture (Join-Path $project 'lib/shared.dart') 'old shared'
Write-Fixture (Join-Path $project 'windows/runner/native.cpp') 'business runner customization'
Write-Fixture (Join-Path $project 'pubspec.yaml') "name: fixture`ndependencies:`n  liquid_glass_widgets: 1.10.0`n  cupertino_icons: 2.0.0 # custom`ndev_dependencies:`n  test: any`n"
$receipt = @{
  schemaVersion=1;skillMarker='flutter-app-design@init-1';state='complete';template=$oldManifest.template
  projectIdentityMaterialized=$true;platforms=@('windows');completedChecks=@('ownership-unit-fixture')
}
Write-Fixture (Join-Path $project '.flutter-app-design-init.json') ($receipt | ConvertTo-Json -Depth 8)
$newManifest = @{
  template=@{id='initialized-blank-flutter';version=23}
  source=@{repository='https://github.com/nekobyran/flutter-design';releaseTag='v1.4.0'}
  pubspecDependencies=@{liquid_glass_widgets='1.11.0';cupertino_icons='1.0.8'}
  files=@($oldManifest.files) + @(@{source='assets/new.dart';target='lib/new.dart'})
}
Write-Fixture (Join-Path $skill 'standard_template_manifest.json') ($newManifest | ConvertTo-Json -Depth 8)
Write-Fixture (Join-Path $skill 'assets/shared.dart') 'new shared'
Write-Fixture (Join-Path $skill 'assets/native.cpp') 'new runner'
Write-Fixture (Join-Path $skill 'assets/deleted.dart') 'new removed locally'
Write-Fixture (Join-Path $skill 'assets/new.dart') 'new component'
$updater = Join-Path $workspace 'skill-package/flutter-app-design/tools/update_standard_template.ps1'
$first = & $updater -Root $project -SkillRoot $skill -BaselineTemplateRoot $baseline -WhatIfOnly | ConvertFrom-Json
Assert-Equal $first.CopiedFiles 2 'dry-run reports unchanged owned file plus new component'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $project 'lib/shared.dart'))) 'old shared' 'dry-run leaves files unchanged'
Assert-Equal (Test-Path (Join-Path $project '.flutter-app-design-template-ownership.json')) $false 'dry-run writes no ownership state'
$updated = & $updater -Root $project -SkillRoot $skill -BaselineTemplateRoot $baseline | ConvertFrom-Json
Assert-Equal ([IO.File]::ReadAllText((Join-Path $project 'lib/shared.dart'))) 'new shared' 'unchanged owned file advances'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $project 'windows/runner/native.cpp'))) 'business runner customization' 'custom native runner preserved'
Assert-Equal (Test-Path (Join-Path $project 'lib/deleted.dart')) $false 'locally deleted owned file stays deleted'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $project 'lib/new.dart'))) 'new component' 'new standard component installed'
$deps = [IO.File]::ReadAllText((Join-Path $project 'pubspec.yaml'))
Assert-Equal ($deps.Contains('liquid_glass_widgets: 1.11.0')) $true 'owned dependency advances'
Assert-Equal ($deps.Contains('cupertino_icons: 2.0.0 # custom')) $true 'custom dependency and comment preserved'
$afterReceipt = Get-Content (Join-Path $project '.flutter-app-design-init.json') -Raw | ConvertFrom-Json
Assert-Equal $afterReceipt.template.version 22 'partial update does not claim complete template upgrade'
Write-Fixture (Join-Path $project 'lib/shared.dart') 'local card customization'
Write-Fixture (Join-Path $skill 'assets/shared.dart') 'newer shared'
$second = & $updater -Root $project -SkillRoot $skill | ConvertFrom-Json
Assert-Equal ([IO.File]::ReadAllText((Join-Path $project 'lib/shared.dart'))) 'local card customization' 'later local edit becomes a preserved fork'
foreach ($entry in $newManifest.files) {
  Write-Fixture (Join-Path $project $entry.target) ([IO.File]::ReadAllText((Join-Path $skill $entry.source)))
}
Write-Fixture (Join-Path $project 'pubspec.yaml') $deps.Replace('cupertino_icons: 2.0.0', 'cupertino_icons: 1.0.8')
$adopted = & $updater -Root $project -SkillRoot $skill | ConvertFrom-Json
$adoptedReceipt = Get-Content (Join-Path $project '.flutter-app-design-init.json') -Raw | ConvertFrom-Json
Assert-Equal $adoptedReceipt.template.version 23 'all resolved forks permit complete version upgrade'
Assert-Equal $adopted.ForkedFiles.Count 0 'matching upstream adopts previously forked files'
$orphan = Join-Path $fixture 'without-provenance'
Write-Fixture (Join-Path $orphan '.flutter-app-design-init.json') ($receipt | ConvertTo-Json -Depth 8)
Write-Fixture (Join-Path $orphan 'lib/shared.dart') 'business content'
$unknown = & $updater -Root $orphan -SkillRoot $skill | ConvertFrom-Json
Assert-Equal $unknown.NeedsBaseline $true 'missing provenance requests exact baseline'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $orphan 'lib/shared.dart'))) 'business content' 'unknown baseline causes no file mutation'
Write-Output "OWNERSHIP_TEST_PASS=$fixture"
