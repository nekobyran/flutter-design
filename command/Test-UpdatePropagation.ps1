#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$FlutterExecutable = 'D:\vibecoding\sdk\flutter\bin\flutter.bat'
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

$workspace = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'FlutterDesign.ActiveSource.ps1')
$repoRoot = Resolve-FlutterDesignActiveSourceRoot -ModuleRoot $workspace -ProjectRoot $workspace
$fixture = Join-Path $workspace ('.tmp/update-propagation-' + [guid]::NewGuid().ToString('n'))
$flutter = $FlutterExecutable
$flutterBin = Split-Path -Parent $flutter
$dart = Join-Path $flutterBin 'dart.bat'
$env:PATH = "$flutterBin;$env:PATH"
$gate = 'D:\vibecoding\project\codex-desktop-keeper\command\Invoke-LowMemoryBuild.ps1'
$pwshPath = 'C:\Users\Administrator\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe'
$command = Join-Path $PSScriptRoot 'Update-FlutterDesign.ps1'
$dartUpdater = Join-Path $repoRoot 'bin/flutter_design_update.dart'
$skill = Join-Path $repoRoot 'skill-package/flutter-app-design'
$activeDependencyPath = $repoRoot.Replace('\', '/')
$activeDependencyPattern = '(?m)^\s+path:\s*[''"]?' +
    [regex]::Escape($activeDependencyPath) + '[''"]?\s*$'

if (-not (Test-Path -LiteralPath $flutter -PathType Leaf)) {
    throw "Flutter executable was not found: $flutter"
}
if (-not (Test-Path -LiteralPath $gate -PathType Leaf)) {
    throw "Low-memory build gate was not found: $gate"
}
New-Item -ItemType Directory -Path $fixture -Force | Out-Null

function Write-Fixture([string]$Path, [string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [IO.File]::WriteAllText($Path, $Text, [Text.UTF8Encoding]::new($false))
}

function Assert-True([bool]$Condition, [string]$Description) {
    if (-not $Condition) { throw "FAILED: $Description" }
    Write-Output "PASS: $Description"
}

function Invoke-GatedFlutter([string]$WorkingDirectory, [string[]]$FlutterArguments) {
    # The gate ends its own process with Environment.Exit, so it must run as a
    # separate process; sharing this script's process would stop the test run
    # after the first child command.
    $quotedArguments = ($FlutterArguments | ForEach-Object { "'" + $_.Replace("'", "''") + "'" }) -join ','
    $command = "& '" + $gate.Replace("'", "''") + "' -Executable '" +
        $flutter.Replace("'", "''") + "' -WorkingDirectory '" +
        $WorkingDirectory.Replace("'", "''") + "' -Arguments @(" + $quotedArguments + ")"
    $startInfo = [Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $pwshPath
    $startInfo.UseShellExecute = $false
    $startInfo.ArgumentList.Add('-NoProfile')
    $startInfo.ArgumentList.Add('-Command')
    $startInfo.ArgumentList.Add($command)
    $process = [Diagnostics.Process]::Start($startInfo)
    try {
        $process.WaitForExit()
        $exitCode = $process.ExitCode
    } finally {
        $process.Dispose()
    }
    if ($exitCode -ne 0) {
        throw "Gated Flutter command failed with exit code $exitCode."
    }
}

try {
    # A real consumer starts without any FlutterDesign dependency. The existing
    # update command has to add the package source and resolve it in place.
    $realConsumer = Join-Path $fixture 'real-consumer'
    Write-Fixture (Join-Path $realConsumer 'pubspec.yaml') @'
name: updater_real_consumer
environment:
  sdk: ^3.12.2
dependencies:
  flutter:
    sdk: flutter
flutter:
  uses-material-design: true
dev_dependencies:
  flutter_test:
    sdk: flutter
'@
    Write-Fixture (Join-Path $realConsumer 'test/package_import_test.dart') @'
import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('consumer imports the upstream public component', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AppWavyProgressIndicator.linear(value: 0.5)),
      ),
    );
    expect(find.byType(AppWavyProgressIndicator), findsOneWidget);
  });
}
'@

    & $command -ProjectRoot $realConsumer -FlutterExecutable $flutter -SkipTemplate
    Assert-True $? 'existing update command resolves the real consumer'
    $realPubspec = [IO.File]::ReadAllText((Join-Path $realConsumer 'pubspec.yaml'))
    Assert-True ($realPubspec -match '(?m)^\s+flutter_design:\s*$') 'real consumer receives the package dependency'
    Assert-True ($realPubspec -match $activeDependencyPattern) 'package dependency points at the active upstream checkout'
    Invoke-GatedFlutter $realConsumer @('test', '--no-pub', 'test/package_import_test.dart')

    Push-Location $realConsumer
    try {
        $cliOutput = @(& $dart run flutter_design:flutter_design_update --dry-run --skip-template --skip-pub-get)
        Assert-True ($LASTEXITCODE -eq 0) 'public package CLI resolves the upstream from a real consumer'
        $cliResult = $cliOutput[-1] | ConvertFrom-Json
        Assert-True ($cliResult.dependencyState -eq 'current' -and $cliResult.dryRun) 'package CLI reports the current source without modifying the consumer'
    } finally {
        Pop-Location
    }

    $realPubspecBefore = [IO.File]::ReadAllText((Join-Path $realConsumer 'pubspec.yaml'))
    & $command -ProjectRoot $realConsumer -FlutterExecutable $flutter -SkipTemplate
    $realPubspecAfter = [IO.File]::ReadAllText((Join-Path $realConsumer 'pubspec.yaml'))
    Assert-True ($realPubspecBefore -ceq $realPubspecAfter) 'repeated updates leave the real pubspec byte-identical'

    # A path dependency remains live: editing upstream source changes what a
    # consumer test observes without another pub get or updater run.
    $pathUpstream = Join-Path $fixture 'path-upstream'
    $pathConsumer = Join-Path $fixture 'path-consumer'
    Write-Fixture (Join-Path $pathUpstream 'pubspec.yaml') @'
name: flutter_design
environment:
  sdk: ^3.12.2
'@
    Write-Fixture (Join-Path $pathUpstream 'lib/flutter_design.dart') "const String upstreamValue = 'v1';`n"
    Write-Fixture (Join-Path $pathConsumer 'pubspec.yaml') @'
name: updater_path_consumer
environment:
  sdk: ^3.12.2
dependencies:
  flutter:
    sdk: flutter
dev_dependencies:
  flutter_test:
    sdk: flutter
'@
    Write-Fixture (Join-Path $pathConsumer 'test/live_path_test.dart') @'
import 'dart:io';

import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reports the currently resolved upstream source', () {
    File('observed-upstream.txt').writeAsStringSync(upstreamValue);
  });
}
'@
    & $dart $dartUpdater --project-root $pathConsumer --package-root $pathUpstream --skip-template --flutter $flutter --dart $dart --pwsh $pwshPath
    Assert-True ($LASTEXITCODE -eq 0) 'path consumer is prepared by the Dart updater'
    Invoke-GatedFlutter $pathConsumer @('test', '--no-pub', 'test/live_path_test.dart')
    $observedFirst = [IO.File]::ReadAllText((Join-Path $pathConsumer 'observed-upstream.txt')).Trim()
    Assert-True ($observedFirst -ceq 'v1') 'consumer observes the first upstream revision'

    Write-Fixture (Join-Path $pathUpstream 'lib/flutter_design.dart') "const String upstreamValue = 'v2';`n"
    Invoke-GatedFlutter $pathConsumer @('test', '--no-pub', 'test/live_path_test.dart')
    $observedSecond = [IO.File]::ReadAllText((Join-Path $pathConsumer 'observed-upstream.txt')).Trim()
    Assert-True ($observedSecond -ceq 'v2') 'upstream edit reaches the consumer without another pub get'

    # The same update command runs the ownership-aware template updater. A
    # business edit to one managed template file must remain a fork.
    $templateConsumer = Join-Path $fixture 'template-consumer'
    $templateZip = Join-Path $skill 'templates/initialized_blank_flutter.zip'
    Expand-Archive -LiteralPath $templateZip -DestinationPath $templateConsumer -Force
    $manifest = Get-Content -LiteralPath (Join-Path $skill 'standard_template_manifest.json') -Raw | ConvertFrom-Json -AsHashtable
    $managed = $manifest.files[0]
    $managedPath = Join-Path $templateConsumer $managed.target
    New-Item -ItemType Directory -Path (Split-Path -Parent $managedPath) -Force | Out-Null
    $forkText = "`n// local updater fork marker`n"
    [IO.File]::AppendAllText($managedPath, $forkText)
    $receipt = @{
        schemaVersion=1
        skillMarker='flutter-app-design@init-1'
        state='complete'
        platforms=@('windows')
        template=@{id=$manifest.template.id;version=$manifest.template.version}
        completedChecks=@('updater-integration-fixture')
        projectIdentityMaterialized=$true
        androidReleaseSigningMaterialized=$false
    }
    Write-Fixture (Join-Path $templateConsumer '.flutter-app-design-init.json') ($receipt | ConvertTo-Json -Depth 8)

    & $command -ProjectRoot $templateConsumer -FlutterExecutable $flutter -SkipPubGet
    Assert-True $? 'existing update command also runs the standard template updater'
    $preserved = [IO.File]::ReadAllText($managedPath)
    Assert-True ($preserved.Contains('local updater fork marker')) 'business template fork is preserved'
    $ownership = Get-Content -LiteralPath (Join-Path $templateConsumer '.flutter-app-design-template-ownership.json') -Raw | ConvertFrom-Json -AsHashtable
    $ownedEntry = $ownership.files[$managed.target]
    Assert-True ($null -ne $ownedEntry -and $ownedEntry.state -eq 'fork') 'fork ownership is recorded for the next update'

    # A separate copy of the initialized template has no ownership baseline.
    # The public Dart updater must fail clearly instead of leaving this project
    # in a silent no-op state.
    $noBaselineConsumer = Join-Path $fixture 'no-ownership-template-consumer'
    Copy-Item -LiteralPath $templateConsumer -Destination $noBaselineConsumer -Recurse -Force
    $fixtureRoot = [IO.Path]::GetFullPath($fixture).TrimEnd('\') + '\'
    $noBaselineOwnership = [IO.Path]::GetFullPath(
        (Join-Path $noBaselineConsumer '.flutter-app-design-template-ownership.json'))
    Assert-True (
        $noBaselineOwnership.StartsWith(
            $fixtureRoot,
            [StringComparison]::OrdinalIgnoreCase)) 'no-baseline fixture path stays inside the task fixture'
    Assert-True (Test-Path -LiteralPath $noBaselineOwnership -PathType Leaf) 'copied template exposes an ownership file to remove'
    Remove-Item -LiteralPath $noBaselineOwnership -Force

    $noBaselineManaged = $manifest.files[0]
    $noBaselineManagedPath = Join-Path $noBaselineConsumer $noBaselineManaged.target
    $noBaselineBefore = [IO.File]::ReadAllText($noBaselineManagedPath)
    $noBaselineReceipt = @{
        schemaVersion=1
        skillMarker='flutter-app-design@init-1'
        state='complete'
        platforms=@('windows')
        template=@{id=$manifest.template.id;version=$manifest.template.version}
        completedChecks=@('no-ownership-baseline-fixture')
        projectIdentityMaterialized=$true
        androidReleaseSigningMaterialized=$false
    }
    Write-Fixture (Join-Path $noBaselineConsumer '.flutter-app-design-init.json') (
        $noBaselineReceipt | ConvertTo-Json -Depth 8)

    $noBaselineOutput = @(& $dart $dartUpdater --project-root $noBaselineConsumer `
        --skip-pub-get --flutter $flutter --dart $dart --pwsh $pwshPath 2>&1)
    $noBaselineExit = $LASTEXITCODE
    Assert-True ($noBaselineExit -ne 0) 'public Dart updater fails without an ownership baseline'
    $noBaselineText = ($noBaselineOutput | ForEach-Object { [string]$_ }) -join "`n"
    Assert-True ($noBaselineText -match 'NeedsBaseline|ownership baseline') 'baseline failure explains the missing ownership baseline'
    $noBaselineAfter = [IO.File]::ReadAllText($noBaselineManagedPath)
    Assert-True ($noBaselineAfter -ceq $noBaselineBefore) 'baseline failure leaves managed source unchanged'

    # A second consumer still holds the previous upstream revision of one
    # managed file. That is exactly the state after an upstream component
    # update, so one update command must copy the current file over it.
    $staleConsumer = Join-Path $fixture 'stale-template-consumer'
    Expand-Archive -LiteralPath $templateZip -DestinationPath $staleConsumer -Force
    $staleManaged = $manifest.files[1]
    $stalePath = Join-Path $staleConsumer $staleManaged.target
    $staleUpstream = [IO.File]::ReadAllText((Join-Path $skill $staleManaged.source))
    $staleContent = "// previous upstream revision`n" + $staleUpstream
    [IO.File]::WriteAllText($stalePath, $staleContent)
    $staleOwnershipPath = Join-Path $staleConsumer '.flutter-app-design-template-ownership.json'
    $staleOwnership = Get-Content -LiteralPath $staleOwnershipPath -Raw | ConvertFrom-Json -AsHashtable
    $staleOwnership.files[$staleManaged.target] = @{
        state='owned'
        content=[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($staleContent))
    }
    [IO.File]::WriteAllText($staleOwnershipPath, ($staleOwnership | ConvertTo-Json -Depth 16))
    Write-Fixture (Join-Path $staleConsumer '.flutter-app-design-init.json') ($receipt | ConvertTo-Json -Depth 8)

    & $command -ProjectRoot $staleConsumer -FlutterExecutable $flutter -SkipPubGet
    Assert-True $? 'update command runs for a consumer holding the previous upstream revision'
    $propagated = [IO.File]::ReadAllText($stalePath)
    Assert-True ($propagated -ceq $staleUpstream) 'canonical update command propagates the upstream managed file'
    $staleOwnershipAfter = Get-Content -LiteralPath $staleOwnershipPath -Raw | ConvertFrom-Json -AsHashtable
    Assert-True ($staleOwnershipAfter.files[$staleManaged.target].state -eq 'owned') 'propagated file stays owned for the next update'

    Write-Output "UPDATE_PROPAGATION_PASS=$fixture"
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
}
