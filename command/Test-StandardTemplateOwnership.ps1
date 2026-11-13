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
function Remove-FixtureQuotes([string]$Text) {
  return $Text.Replace("'", '').Replace('"', '')
}
# Resolve the dependencies block the way a consumer project reads it: a plain
# version, an inline flow mapping, or a nested block mapping.
function Get-FixtureDependencies([string]$Text) {
  $values = @{}
  $key = $null
  $inBlock = $false
  foreach ($line in ($Text -split "`r?`n")) {
    if ($line -match '^dependencies\s*:') { $inBlock = $true; continue }
    if ($line -match '^[^\s#]') { $inBlock = $false; continue }
    if (!$inBlock) { continue }
    $nested = [regex]::Match($line, '^\s{4,}(?<name>[A-Za-z0-9_]+)\s*:\s*(?<value>[^#]*?)\s*$')
    if ($nested.Success -and $null -ne $key) {
      $values[$key] = '{' + $nested.Groups['name'].Value + ': ' + (Remove-FixtureQuotes $nested.Groups['value'].Value.Trim()) + '}'
      continue
    }
    $plain = [regex]::Match($line, '^\s+(?<name>[A-Za-z0-9_]+)\s*:\s*(?<value>[^#]*?)\s*$')
    if ($plain.Success) {
      $key = $plain.Groups['name'].Value
      $values[$key] = (Remove-FixtureQuotes $plain.Groups['value'].Value.Trim())
    }
  }
  return $values
}
$oldManifest = @{
  template=@{id='initialized-blank-flutter';version=22}
  pubspecDependencies=@{liquid_glass_widgets='1.10.0';cupertino_icons='1.0.8';multi_window='{path: plugin/multi_window}'}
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
$fixturePubspec = "name: fixture`ndependencies:`n  liquid_glass_widgets: 1.10.0`n  cupertino_icons: 2.0.0 # custom`ndev_dependencies:`n  test: any`nflutter:`n  uses-material-design: true`n  assets:`n    - assets/business_logo.png # business asset`n"
Write-Fixture (Join-Path $project 'pubspec.yaml') $fixturePubspec
$receipt = @{
  schemaVersion=1;skillMarker='flutter-app-design@init-1';state='complete';template=$oldManifest.template
  projectIdentityMaterialized=$true;platforms=@('windows');completedChecks=@('ownership-unit-fixture')
}
Write-Fixture (Join-Path $project '.flutter-app-design-init.json') ($receipt | ConvertTo-Json -Depth 8)
$newManifest = @{
  template=@{id='initialized-blank-flutter';version=23}
  source=@{repository='https://github.com/nekobyran/flutter-design';releaseTag='v1.4.0'}
  pubspecDependencies=@{liquid_glass_widgets='1.11.0';cupertino_icons='1.0.8';flutter_design_windows='{path: plugin/flutter_design_windows}'}
  pubspecAssets=@('components/component_requirements.json';'skill-package/flutter-app-design/component_index.json')
  files=@($oldManifest.files) + @(
    @{source='assets/new.dart';target='lib/new.dart'},
    @{source='assets/plugin/flutter_design_windows/pubspec.yaml';target='plugin/flutter_design_windows/pubspec.yaml'},
    @{source='assets/plugin/flutter_design_windows/windows/CMakeLists.txt';target='plugin/flutter_design_windows/windows/CMakeLists.txt'}
  )
}
Write-Fixture (Join-Path $skill 'standard_template_manifest.json') ($newManifest | ConvertTo-Json -Depth 8)
Write-Fixture (Join-Path $skill 'assets/shared.dart') 'new shared'
Write-Fixture (Join-Path $skill 'assets/native.cpp') 'new runner'
Write-Fixture (Join-Path $skill 'assets/deleted.dart') 'new removed locally'
Write-Fixture (Join-Path $skill 'assets/new.dart') 'new component'
Write-Fixture (Join-Path $skill 'assets/plugin/flutter_design_windows/pubspec.yaml') "name: flutter_design_windows`nflutter:`n  plugin:`n    platforms:`n      windows:`n        pluginClass: FlutterDesignWindowsPlugin`n"
Write-Fixture (Join-Path $skill 'assets/plugin/flutter_design_windows/windows/CMakeLists.txt') "add_library(flutter_design_windows PLUGIN`n  flutter_design_windows_plugin.cpp)`n"
$updater = Join-Path $workspace 'skill-package/flutter-app-design/tools/update_standard_template.ps1'
$first = & $updater -Root $project -SkillRoot $skill -BaselineTemplateRoot $baseline -WhatIfOnly | ConvertFrom-Json
Assert-Equal $first.CopiedFiles 4 'dry-run reports advanced owned file, new component and the two native plugin files'
Assert-Equal $first.PubspecAssetChanges 2 'dry-run reports the two missing standard asset registrations'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $project 'lib/shared.dart'))) 'old shared' 'dry-run leaves files unchanged'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $project 'pubspec.yaml'))) $fixturePubspec 'dry-run leaves asset registration unchanged'
Assert-Equal (Test-Path (Join-Path $project '.flutter-app-design-template-ownership.json')) $false 'dry-run writes no ownership state'
$updated = & $updater -Root $project -SkillRoot $skill -BaselineTemplateRoot $baseline | ConvertFrom-Json
Assert-Equal ([IO.File]::ReadAllText((Join-Path $project 'lib/shared.dart'))) 'new shared' 'unchanged owned file advances'
$assetText = [IO.File]::ReadAllText((Join-Path $project 'pubspec.yaml'))
Assert-Equal $updated.PubspecAssetChanges 2 'missing standard assets are registered once'
Assert-Equal ($assetText.Contains('    - assets/business_logo.png # business asset')) $true 'business asset and its comment are preserved'
Assert-Equal ($assetText.Contains("    - components/component_requirements.json`n")) $true 'component requirements asset is registered'
Assert-Equal ($assetText.Contains("    - skill-package/flutter-app-design/component_index.json`n")) $true 'component index asset is registered'
Assert-Equal ($assetText.Contains('  uses-material-design: true')) $true 'other flutter settings are preserved'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $project 'windows/runner/native.cpp'))) 'business runner customization' 'custom native runner preserved'
Assert-Equal (Test-Path (Join-Path $project 'lib/deleted.dart')) $false 'locally deleted owned file stays deleted'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $project 'lib/new.dart'))) 'new component' 'new standard component installed'
$deps = [IO.File]::ReadAllText((Join-Path $project 'pubspec.yaml'))
Assert-Equal ($deps.Contains('liquid_glass_widgets: 1.11.0')) $true 'owned dependency advances'
Assert-Equal ($deps.Contains('cupertino_icons: 2.0.0 # custom')) $true 'custom dependency and comment preserved'
$stockDeps = Get-FixtureDependencies $deps
Assert-Equal $stockDeps['flutter_design_windows'] '{path: plugin/flutter_design_windows}' 'stock host gains the native Windows path dependency'
$pluginRoot = Join-Path $project 'plugin/flutter_design_windows'
Assert-Equal (Test-Path (Join-Path $pluginRoot 'windows/CMakeLists.txt')) $true 'native plugin sources land next to the new dependency'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $pluginRoot 'pubspec.yaml'))).Contains('windows:') $true 'dependency target is a real Windows plugin'
$stockState = Get-Content (Join-Path $project '.flutter-app-design-template-ownership.json') -Raw | ConvertFrom-Json
Assert-Equal $stockState.dependencies.flutter_design_windows.state 'owned' 'ownership state tracks the native dependency'
Assert-Equal $stockState.dependencies.flutter_design_windows.version '{path: plugin/flutter_design_windows}' 'ownership state stores the canonical dependency value'
Assert-Equal $stockState.assets.'components/component_requirements.json'.state 'owned' 'ownership state tracks the component requirements asset'
Assert-Equal $stockState.assets.'skill-package/flutter-app-design/component_index.json'.state 'owned' 'ownership state tracks the component index asset'
$afterReceipt = Get-Content (Join-Path $project '.flutter-app-design-init.json') -Raw | ConvertFrom-Json
Assert-Equal $afterReceipt.template.version 22 'partial update does not claim complete template upgrade'
Write-Fixture (Join-Path $project 'lib/shared.dart') 'local card customization'
Write-Fixture (Join-Path $skill 'assets/shared.dart') 'newer shared'
$depsBeforeRerun = [IO.File]::ReadAllText((Join-Path $project 'pubspec.yaml'))
$second = & $updater -Root $project -SkillRoot $skill | ConvertFrom-Json
Assert-Equal $second.PubspecDependencyChanges 0 'a matching path dependency is idempotent'
Assert-Equal $second.PubspecAssetChanges 0 'registered standard assets are idempotent'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $project 'pubspec.yaml'))) $depsBeforeRerun 'idempotent run rewrites no dependency line'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $project 'lib/shared.dart'))) 'local card customization' 'later local edit becomes a preserved fork'
foreach ($entry in $newManifest.files) {
  Write-Fixture (Join-Path $project $entry.target) ([IO.File]::ReadAllText((Join-Path $skill $entry.source)))
}
Write-Fixture (Join-Path $project 'pubspec.yaml') $deps.Replace('cupertino_icons: 2.0.0', 'cupertino_icons: 1.0.8')
$adopted = & $updater -Root $project -SkillRoot $skill | ConvertFrom-Json
$adoptedReceipt = Get-Content (Join-Path $project '.flutter-app-design-init.json') -Raw | ConvertFrom-Json
Assert-Equal $adoptedReceipt.template.version 23 'all resolved forks permit complete version upgrade'
Assert-Equal $adopted.ForkedFiles.Count 0 'matching upstream adopts previously forked files'

# Path dependency boundaries: block form, inline flow form and a consumer override.
$blockForm = Join-Path $fixture 'path-block-form'
Write-Fixture (Join-Path $blockForm '.flutter-app-design-init.json') ($receipt | ConvertTo-Json -Depth 8)
$blockDeps = "name: blockform`ndependencies:`n  flutter:`n    sdk: flutter`n  # Comment between entries stays put.`n  liquid_glass_widgets: 1.11.0`n  flutter_design_windows:`n    path: plugin/flutter_design_windows`n`ndev_dependencies:`n  test: any`n"
Write-Fixture (Join-Path $blockForm 'pubspec.yaml') $blockDeps
$blockRun = & $updater -Root $blockForm -SkillRoot $skill -BaselineTemplateRoot $baseline | ConvertFrom-Json
Assert-Equal (Get-FixtureDependencies ([IO.File]::ReadAllText((Join-Path $blockForm 'pubspec.yaml'))))['flutter_design_windows'] '{path: plugin/flutter_design_windows}' 'block path dependency resolves after update'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $blockForm 'pubspec.yaml'))) $blockDeps 'already correct block path dependency keeps its exact text'
Assert-Equal $blockRun.PubspecDependencyChanges 0 'already correct block path dependency is idempotent'
Assert-Equal ($blockRun.DependencyOverrides -contains 'flutter_design_windows') $false 'standard path dependency stays owned, not a fork'

$flowForm = Join-Path $fixture 'path-flow-form'
Write-Fixture (Join-Path $flowForm '.flutter-app-design-init.json') ($receipt | ConvertTo-Json -Depth 8)
$flowDeps = "name: flowform`r`n# keep this comment`r`ndependencies:`r`n  liquid_glass_widgets: 1.10.0 # pinned`r`n  flutter_design_windows: {path: 'plugin/flutter_design_windows'}`r`ndev_dependencies:`r`n  test: any`r`n"
Write-Fixture (Join-Path $flowForm 'pubspec.yaml') $flowDeps
$flowRun = & $updater -Root $flowForm -SkillRoot $skill -BaselineTemplateRoot $baseline | ConvertFrom-Json
$flowText = [IO.File]::ReadAllText((Join-Path $flowForm 'pubspec.yaml'))
Assert-Equal (Get-FixtureDependencies $flowText)['flutter_design_windows'] '{path: plugin/flutter_design_windows}' 'inline flow path dependency resolves after update'
Assert-Equal ($flowText.Contains("flutter_design_windows: {path: 'plugin/flutter_design_windows'}")) $true 'inline flow path dependency keeps its written form'
Assert-Equal ($flowText.Contains('liquid_glass_widgets: 1.11.0 # pinned')) $true 'owned version advances and keeps its comment'
Assert-Equal ($flowText -notmatch "[^`r]`n") $true 'CRLF line endings preserved with no bare LF'
Assert-Equal ($flowRun.DependencyOverrides -contains 'flutter_design_windows') $false 'inline flow standard dependency is not a fork'

$customPath = Join-Path $fixture 'path-custom-override'
Write-Fixture (Join-Path $customPath '.flutter-app-design-init.json') ($receipt | ConvertTo-Json -Depth 8)
Write-Fixture (Join-Path $customPath 'pubspec.yaml') "name: custompath`ndependencies:`n  liquid_glass_widgets: 1.10.0`n  flutter_design_windows:`n    path: ../business_windows`ndev_dependencies:`n  test: any`n"
$customRun = & $updater -Root $customPath -SkillRoot $skill -BaselineTemplateRoot $baseline | ConvertFrom-Json
$customText = [IO.File]::ReadAllText((Join-Path $customPath 'pubspec.yaml'))
Assert-Equal (Get-FixtureDependencies $customText)['flutter_design_windows'] '{path: ../business_windows}' 'consumer path override is preserved'
Assert-Equal (Get-FixtureDependencies $customText)['liquid_glass_widgets'] '1.11.0' 'owned version still advances beside a dependency override'
Assert-Equal ($customRun.DependencyOverrides -contains 'flutter_design_windows') $true 'overridden path dependency is reported as a fork'

# Canonical baseline: ownership recorded exactly the way Sync-StandardTemplate.ps1
# writes it, so the path dependency is already stored as its canonical value.
$canonicalBaseline = Join-Path $fixture 'canonical-baseline'
Write-Fixture (Join-Path $canonicalBaseline '.flutter-app-design-template.json') (@{template=$newManifest.template;standardTemplateAutoUpdate=@{sourceReleaseTag='v1.4.0'}} | ConvertTo-Json -Depth 8)
Write-Fixture (Join-Path $canonicalBaseline 'standard_template_manifest.json') ($newManifest | ConvertTo-Json -Depth 8)
foreach ($entry in $newManifest.files) {
  Write-Fixture (Join-Path $canonicalBaseline $entry.target) ([IO.File]::ReadAllText((Join-Path $skill $entry.source)))
}
$canonicalProject = Join-Path $fixture 'canonical-project'
Write-Fixture (Join-Path $canonicalProject '.flutter-app-design-init.json') ($receipt | ConvertTo-Json -Depth 8)
foreach ($entry in $newManifest.files) {
  Write-Fixture (Join-Path $canonicalProject $entry.target) ([IO.File]::ReadAllText((Join-Path $skill $entry.source)))
}
$canonicalDeps = "name: canonical`ndependencies:`n  liquid_glass_widgets: 1.11.0`n  cupertino_icons: 1.0.8`n  flutter_design_windows:`n    path: plugin/flutter_design_windows`ndev_dependencies:`n  test: any`nflutter:`n  assets:`n    - components/component_requirements.json`n    - skill-package/flutter-app-design/component_index.json`n"
Write-Fixture (Join-Path $canonicalProject 'pubspec.yaml') $canonicalDeps
$canonicalRun = & $updater -Root $canonicalProject -SkillRoot $skill -BaselineTemplateRoot $canonicalBaseline | ConvertFrom-Json
Assert-Equal $canonicalRun.NeedsBaseline $false 'canonical ownership baseline is accepted as the previous template'
Assert-Equal $canonicalRun.CopiedFiles 0 'canonical project matches every owned file'
Assert-Equal $canonicalRun.PubspecDependencyChanges 0 'canonical ownership baseline keeps the path dependency owned'
Assert-Equal $canonicalRun.PubspecAssetChanges 0 'canonical ownership baseline keeps assets registered'
Assert-Equal $canonicalRun.AssetsSchemaMigrated $false 'canonical ownership state already carries assets'
Assert-Equal ($canonicalRun.DependencyOverrides -contains 'flutter_design_windows') $false 'canonical ownership baseline records no dependency fork'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $canonicalProject 'pubspec.yaml'))) $canonicalDeps 'canonical baseline leaves the dependency block untouched'

# A dependency the new manifest no longer declares is retired with its
# ownership baseline only while the consumer still carries the owned value.
$removalSkill = Join-Path $fixture 'removal-skill'
Write-Fixture (Join-Path $removalSkill 'standard_template_manifest.json') (@{
  template=@{id='initialized-blank-flutter';version=23}
  source=@{repository='https://github.com/nekobyran/flutter-design';releaseTag='v1.4.1'}
  pubspecDependencies=@{flutter_design_glass='{path: plugin/flutter_design_glass}';cupertino_icons='1.0.8'}
  retiredPubspecDependencies=@('liquid_glass_widgets')
  files=@()
} | ConvertTo-Json -Depth 8)
$removal = Join-Path $fixture 'dependency-removal'
Write-Fixture (Join-Path $removal '.flutter-app-design-init.json') ($receipt | ConvertTo-Json -Depth 8)
$removalPubspec = "name: removal`ndependencies:`n  flutter:`n    sdk: flutter`n  # Old glass is replaced by the managed package.`n  liquid_glass_widgets: 1.10.0 # old glass`n  cupertino_icons: 1.0.8`n  multi_window:`n    path: plugin/multi_window`n  app_business_path:`n    path: ../business_app`ndev_dependencies:`n  test: any`n"
Write-Fixture (Join-Path $removal 'pubspec.yaml') $removalPubspec
$removalDry = & $updater -Root $removal -SkillRoot $removalSkill -BaselineTemplateRoot $baseline -WhatIfOnly | ConvertFrom-Json
Assert-Equal $removalDry.PubspecDependencyChanges 2 'dry-run reports the retired dependency and the new managed path dependency'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $removal 'pubspec.yaml'))) $removalPubspec 'dry-run keeps the consumer dependency block unchanged'
Assert-Equal (Test-Path (Join-Path $removal '.flutter-app-design-template-ownership.json')) $false 'dry-run keeps no retired dependency baseline'
$removalRun = & $updater -Root $removal -SkillRoot $removalSkill -BaselineTemplateRoot $baseline | ConvertFrom-Json
$removalText = [IO.File]::ReadAllText((Join-Path $removal 'pubspec.yaml'))
Assert-Equal ($removalRun.RemovedDependencies -contains 'liquid_glass_widgets') $true 'retired owned dependency is reported'
Assert-Equal ($removalText.Contains('liquid_glass_widgets')) $false 'retired owned dependency leaves the dependency block'
Assert-Equal (Get-FixtureDependencies $removalText)['flutter_design_glass'] '{path: plugin/flutter_design_glass}' 'managed glass path dependency is added'
Assert-Equal (Get-FixtureDependencies $removalText)['multi_window'] '{path: plugin/multi_window}' 'old owned dependency outside the retired list is preserved'
Assert-Equal ($removalRun.DependencyOverrides -contains 'multi_window') $false 'unlisted old owned dependency is not reported as an override'
Assert-Equal ($removalText.Contains("  app_business_path:`n    path: ../business_app`n")) $true 'application path dependency is preserved'
Assert-Equal ($removalText.Contains('  # Old glass is replaced by the managed package.')) $true 'surrounding dependency comments are preserved'
$removalState = Get-Content (Join-Path $removal '.flutter-app-design-template-ownership.json') -Raw | ConvertFrom-Json
Assert-Equal ($removalState.dependencies.PSObject.Properties.Name -contains 'liquid_glass_widgets') $false 'retired dependency baseline is removed'
Assert-Equal $removalState.dependencies.multi_window.state 'owned' 'unlisted old owned dependency keeps its baseline'
Assert-Equal $removalState.dependencies.flutter_design_glass.state 'owned' 'managed glass dependency is recorded as owned'
Assert-Equal $removalState.dependencies.flutter_design_glass.version '{path: plugin/flutter_design_glass}' 'managed glass dependency baseline stores the canonical value'

$removalFork = Join-Path $fixture 'dependency-removal-fork'
Write-Fixture (Join-Path $removalFork '.flutter-app-design-init.json') ($receipt | ConvertTo-Json -Depth 8)
$forkPubspec = "name: removal_fork`ndependencies:`n  liquid_glass_widgets:`n    path: ../business_glass`n  cupertino_icons: 1.0.8`ndev_dependencies:`n  test: any`n"
Write-Fixture (Join-Path $removalFork 'pubspec.yaml') $forkPubspec
$forkRun = & $updater -Root $removalFork -SkillRoot $removalSkill -BaselineTemplateRoot $baseline | ConvertFrom-Json
$forkText = [IO.File]::ReadAllText((Join-Path $removalFork 'pubspec.yaml'))
Assert-Equal ($forkText.Contains("  liquid_glass_widgets:`n    path: ../business_glass`n")) $true 'custom path dependency is preserved'
Assert-Equal (Get-FixtureDependencies $forkText)['flutter_design_glass'] '{path: plugin/flutter_design_glass}' 'managed glass dependency is still added beside the fork'
Assert-Equal ($forkRun.DependencyOverrides -contains 'liquid_glass_widgets') $true 'customized retired dependency is reported as a fork'
Assert-Equal ($forkRun.RemovedDependencies -contains 'liquid_glass_widgets') $false 'customized retired dependency is not removed'
$forkState = Get-Content (Join-Path $removalFork '.flutter-app-design-template-ownership.json') -Raw | ConvertFrom-Json
Assert-Equal $forkState.dependencies.liquid_glass_widgets.state 'fork' 'customized retired dependency keeps a fork baseline'

$removalAbsent = Join-Path $fixture 'dependency-removal-absent'
Write-Fixture (Join-Path $removalAbsent '.flutter-app-design-init.json') ($receipt | ConvertTo-Json -Depth 8)
Write-Fixture (Join-Path $removalAbsent 'pubspec.yaml') "name: removal_absent`ndependencies:`n  cupertino_icons: 1.0.8`ndev_dependencies:`n  test: any`n"
$absentRun = & $updater -Root $removalAbsent -SkillRoot $removalSkill -BaselineTemplateRoot $baseline | ConvertFrom-Json
Assert-Equal ($absentRun.DependencyOverrides -contains 'liquid_glass_widgets') $false 'already deleted retired dependency is not reported as an override'
Assert-Equal ($absentRun.RemovedDependencies -contains 'liquid_glass_widgets') $false 'already deleted retired dependency needs no removal'

# Ownership written before asset management has no assets map. The migration
# adopts the path a consumer already registered and appends the missing one.
$assetMigration = Join-Path $fixture 'asset-schema-migration'
Write-Fixture (Join-Path $assetMigration '.flutter-app-design-init.json') ($receipt | ConvertTo-Json -Depth 8)
Write-Fixture (Join-Path $assetMigration '.flutter-app-design-template-ownership.json') (@{
  schemaVersion=1;templateId=$newManifest.template.id;templateVersion=22
  sourceReleaseTag='v1.3.4';files=@{};dependencies=@{}
} | ConvertTo-Json -Depth 8)
$migrationPubspec = "name: assetmigration`r`nflutter:`r`n  uses-material-design: true`r`n  assets:`r`n    - assets/own_splash.png`r`n    - skill-package/flutter-app-design/component_index.json # already here`r`n"
Write-Fixture (Join-Path $assetMigration 'pubspec.yaml') $migrationPubspec
$migrationRun = & $updater -Root $assetMigration -SkillRoot $skill | ConvertFrom-Json
$migrationText = [IO.File]::ReadAllText((Join-Path $assetMigration 'pubspec.yaml'))
Assert-Equal $migrationRun.AssetsSchemaMigrated $true 'ownership without assets performs the explicit schema migration'
Assert-Equal $migrationRun.PubspecAssetChanges 1 'migration appends only the missing standard asset'
Assert-Equal ($migrationText.Contains('    - skill-package/flutter-app-design/component_index.json # already here')) $true 'existing identical asset entry and comment stay untouched'
Assert-Equal ($migrationText.Contains('    - components/component_requirements.json')) $true 'migration registers the missing standard asset'
Assert-Equal ([regex]::Matches($migrationText, 'component_index\.json')).Count 1 'migration never duplicates an existing asset entry'
Assert-Equal ($migrationText -notmatch "[^`r]`n") $true 'asset insertion preserves CRLF line endings'
$migrationState = Get-Content (Join-Path $assetMigration '.flutter-app-design-template-ownership.json') -Raw | ConvertFrom-Json
Assert-Equal $migrationState.assets.'components/component_requirements.json'.state 'owned' 'migration records the appended asset as owned'
Assert-Equal $migrationState.assets.'skill-package/flutter-app-design/component_index.json'.state 'owned' 'migration records the adopted asset as owned'

# A template whose flutter block only carries the commented stock hint needs a
# new real assets block; the commented example must stay a comment.
$assetCreate = Join-Path $fixture 'asset-create-block'
Write-Fixture (Join-Path $assetCreate '.flutter-app-design-init.json') ($receipt | ConvertTo-Json -Depth 8)
$createPubspec = "name: assetcreate`nflutter:`n  uses-material-design: true`n  # assets:`n  #   - images/example.png`n"
Write-Fixture (Join-Path $assetCreate 'pubspec.yaml') $createPubspec
$createRun = & $updater -Root $assetCreate -SkillRoot $skill -BaselineTemplateRoot $baseline | ConvertFrom-Json
$createText = [IO.File]::ReadAllText((Join-Path $assetCreate 'pubspec.yaml'))
Assert-Equal $createRun.PubspecAssetChanges 2 'a flutter block without assets gains both standard registrations'
Assert-Equal ($createText.Contains("  assets:`n    - components/component_requirements.json`n    - skill-package/flutter-app-design/component_index.json`n")) $true 'new assets block keeps the standard indentation and order'
Assert-Equal ($createText.Contains('  # assets:')) $true 'commented stock assets hint is left untouched'
Assert-Equal ($createText.Contains('  #   - images/example.png')) $true 'commented stock asset example is left untouched'
Assert-Equal ($createText.Contains('  uses-material-design: true')) $true 'existing flutter setting stays in place'
$createSecond = & $updater -Root $assetCreate -SkillRoot $skill | ConvertFrom-Json
Assert-Equal $createSecond.PubspecAssetChanges 0 'the generated assets block is idempotent'

# A standard registration removed locally is a consumer decision and is never
# re-added by a later update.
Write-Fixture (Join-Path $assetMigration 'pubspec.yaml') $migrationText.Replace("    - components/component_requirements.json`r`n", '')
$removedRun = & $updater -Root $assetMigration -SkillRoot $skill | ConvertFrom-Json
$removedText = [IO.File]::ReadAllText((Join-Path $assetMigration 'pubspec.yaml'))
Assert-Equal $removedRun.PubspecAssetChanges 0 'locally removed owned asset is not re-added'
Assert-Equal ($removedRun.AssetOverrides -contains 'components/component_requirements.json') $true 'locally removed owned asset is reported as an override'
Assert-Equal ($removedText.Contains('components/component_requirements.json')) $false 'locally removed owned asset stays removed'

$orphan = Join-Path $fixture 'without-provenance'
Write-Fixture (Join-Path $orphan '.flutter-app-design-init.json') ($receipt | ConvertTo-Json -Depth 8)
Write-Fixture (Join-Path $orphan 'lib/shared.dart') 'business content'
$orphanPubspec = "name: orphan`nflutter:`n  assets:`n    - assets/only_business.png`n"
Write-Fixture (Join-Path $orphan 'pubspec.yaml') $orphanPubspec
$unknown = & $updater -Root $orphan -SkillRoot $skill | ConvertFrom-Json
Assert-Equal $unknown.NeedsBaseline $true 'missing provenance requests exact baseline'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $orphan 'lib/shared.dart'))) 'business content' 'unknown baseline causes no file mutation'
Assert-Equal ([IO.File]::ReadAllText((Join-Path $orphan 'pubspec.yaml'))) $orphanPubspec 'missing provenance registers no assets'

# The template build writes the same asset ownership map for new projects.
$syncRoot = Join-Path $fixture 'sync-template'
$syncCommand = Join-Path $syncRoot 'command'
$syncSkill = Join-Path $syncRoot 'skill-package/flutter-app-design'
$syncTemplate = Join-Path $syncSkill 'templates/initialized_blank_flutter'
New-Item -ItemType Directory -Path $syncCommand,$syncTemplate -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $workspace 'command/Sync-StandardTemplate.ps1') -Destination (Join-Path $syncCommand 'Sync-StandardTemplate.ps1') -Force
Write-Fixture (Join-Path $syncSkill 'standard_template_manifest.json') (@{
  schemaVersion=1;template=@{id='initialized-blank-flutter';version=99}
  source=@{releaseTag='v9.9.9'}
  files=@();pubspecDependencies=@{}
  pubspecAssets=@('components/component_requirements.json';'skill-package/flutter-app-design/component_index.json')
} | ConvertTo-Json -Depth 8)
Write-Fixture (Join-Path $syncTemplate '.flutter-app-design-template.json') (@{
  template=@{id='initialized-blank-flutter';version=1}
  standardTemplateAutoUpdate=@{sourceReleaseTag='v0'}
} | ConvertTo-Json -Depth 8)
& (Join-Path $syncCommand 'Sync-StandardTemplate.ps1') | Out-Null
$syncState = Get-Content (Join-Path $syncTemplate '.flutter-app-design-template-ownership.json') -Raw | ConvertFrom-Json
Assert-Equal $syncState.assets.'components/component_requirements.json'.state 'owned' 'template build records the component requirements asset'
Assert-Equal $syncState.assets.'skill-package/flutter-app-design/component_index.json'.state 'owned' 'template build records the component index asset'
Assert-Equal (@($syncState.files.PSObject.Properties).Count) 0 'template build keeps its managed file map'
Write-Output "OWNERSHIP_TEST_PASS=$fixture"
