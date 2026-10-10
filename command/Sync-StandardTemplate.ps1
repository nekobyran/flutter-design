#requires -Version 7.0
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$skill = Join-Path $root 'skill-package/flutter-app-design'
$template = Join-Path $skill 'templates/initialized_blank_flutter'
$manifest = Get-Content (Join-Path $skill 'standard_template_manifest.json') -Raw | ConvertFrom-Json -AsHashtable
$state = @{
  schemaVersion=1; templateId=$manifest.template.id
  templateVersion=$manifest.template.version
  sourceReleaseTag=$manifest.source.releaseTag
  files=@{}; dependencies=@{}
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
Copy-Item -LiteralPath (Join-Path $skill 'standard_template_manifest.json') -Destination (Join-Path $template 'standard_template_manifest.json') -Force
[IO.File]::WriteAllText((Join-Path $template '.flutter-app-design-template-ownership.json'), ($state | ConvertTo-Json -Depth 16))
$zipPath = Join-Path $skill 'templates/initialized_blank_flutter.zip'
$newZip = Join-Path $root '.tmp/initialized-blank-final.zip'
New-Item -ItemType Directory -Path (Split-Path -Parent $newZip) -Force | Out-Null
if (Test-Path -LiteralPath $newZip) { Remove-Item -LiteralPath $newZip -Force }
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory($template, $newZip)
Copy-Item -LiteralPath $newZip -Destination $zipPath -Force
Write-Output "STANDARD_TEMPLATE_SYNC_PASS=version$($manifest.template.version); files=$($manifest.files.Count); ownership=content-baseline"
