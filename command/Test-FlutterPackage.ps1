#requires -Version 7.0
[CmdletBinding()]
param(
    [switch]$SkipRootTests,
    [string]$FlutterExecutable = 'D:\vibecoding\sdk\flutter\bin\flutter.bat'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

$root = Split-Path -Parent $PSScriptRoot
$consumer = Join-Path $root 'tool/package_consumer_smoke'
$preferredLocalAppData = 'D:\vibecoding\sdk\localappdata'
$env:LOCALAPPDATA = if (Test-Path -LiteralPath 'D:\vibecoding\sdk') {
    $preferredLocalAppData
} else {
    Join-Path $root 'build/package-localappdata'
}
New-Item -ItemType Directory -Force -Path $env:LOCALAPPDATA | Out-Null

# The gate runs the toolchain the caller selects, so a versioned SDK can be
# passed explicitly. No-argument callers keep the shared SDK default.
$sdkRoot = 'D:\vibecoding\sdk'
$flutter = $FlutterExecutable
if (-not (Test-Path -LiteralPath $flutter -PathType Leaf)) {
    throw "Flutter executable was not found: $flutter"
}
$flutterBin = Split-Path -Parent $flutter
$env:PATH = "$flutterBin;$env:PATH"
$env:PUB_CACHE = Join-Path $sdkRoot 'flutter-pub-cache'
New-Item -ItemType Directory -Force -Path $env:PUB_CACHE | Out-Null

function Invoke-Step([string]$Name, [scriptblock]$Action) {
    Write-Output "STEP_BEGIN $Name"
    & $Action
    if ($LASTEXITCODE -ne 0) {
        throw "$Name failed with exit code $LASTEXITCODE"
    }
    Write-Output "STEP_PASS $Name exit=0"
}

function Invoke-ConsumerTest([string]$TestFile) {
    $maxAttempts = 2
    for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
        $lines = @(& $flutter test --no-pub --concurrency=1 $TestFile 2>&1)
        $exitCode = $LASTEXITCODE
        $lines | ForEach-Object { Write-Output $_ }
        if ($exitCode -eq 0) {
            return
        }

        $text = $lines -join "`n"
        $hostFailure = $text -match 'Connection closed before test suite loaded|did not complete|flutter_tester(?:\.exe)? did not complete'
        if (-not $hostFailure -or $attempt -ge $maxAttempts) {
            $global:LASTEXITCODE = $exitCode
            return
        }

        Write-Output "Consumer Flutter test host failed; retrying $([IO.Path]::GetFileName($TestFile)) in isolation."
    }
}

# Recursive removal is only ever allowed on a resolved absolute path that sits
# directly below the caller's own output root. Anything else is refused instead
# of being deleted.
function Remove-OutputTree {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$AllowedParent
    )
    if (-not (Test-Path -LiteralPath $Path)) { return }
    $resolved = (Resolve-Path -LiteralPath $Path).Path
    $parent = (Resolve-Path -LiteralPath $AllowedParent).Path
    $prefix = $parent.TrimEnd([char]92) + [IO.Path]::DirectorySeparatorChar
    if (-not $resolved.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to remove '$resolved': it is outside '$parent'."
    }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}

# Fixture state is identified by relative path, size and write time: no hashing,
# and no generated tooling directories or stray logs are included.
function Get-FixtureState {
    param([Parameter(Mandatory)][string]$Path)
    $prefix = $Path.Length + 1
    Get-ChildItem -LiteralPath $Path -Recurse -File -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch '\\(build|\.dart_tool)\\' -and $_.Extension -ne '.log' } |
        ForEach-Object { "$($_.FullName.Substring($prefix))|$($_.Length)|$($_.LastWriteTimeUtc.Ticks)" } |
        Sort-Object
}

function Get-ZipEntryBytes {
    param([Parameter(Mandatory)][IO.Compression.ZipArchiveEntry]$Entry)
    $stream = $Entry.Open()
    try {
        $memory = [IO.MemoryStream]::new()
        try {
            $stream.CopyTo($memory)
            return $memory.ToArray()
        } finally {
            $memory.Dispose()
        }
    } finally {
        $stream.Dispose()
    }
}

function Assert-ByteEqual {
    param(
        [Parameter(Mandatory)][byte[]]$Expected,
        [Parameter(Mandatory)][byte[]]$Actual,
        [Parameter(Mandatory)][string]$Label
    )
    if ($Expected.Length -ne $Actual.Length) {
        throw "Package parity mismatch (size) for $Label : source has $($Expected.Length) bytes, archive has $($Actual.Length)."
    }
    if (-not [System.Linq.Enumerable]::SequenceEqual[byte]($Expected, $Actual)) {
        throw "Package parity mismatch (content) for $Label."
    }
}

function New-PackageArchive {
    $pubspec = Get-Content -LiteralPath (Join-Path $root 'pubspec.yaml') -Raw
    $match = [regex]::Match($pubspec, '(?m)^version:\s*(?<version>\S+)\s*$')
    if (-not $match.Success) {
        throw 'pubspec.yaml does not contain a package version.'
    }

    $version = $match.Groups['version'].Value
    # This package is distributed as a local ZIP (publish_to: none), so the
    # pub.dev hosting requirement never applies to it. The archive carries the
    # native plugin as a relative path dependency, which is exactly what a
    # downstream project consumes.
    if ($pubspec -notmatch "(?m)^publish_to:\s*'?none'?\s*(#.*)?$") {
        throw 'pubspec.yaml is not marked publish_to: none; the local ZIP distribution contract does not hold.'
    }
    $output = Join-Path $root 'build/package'
    New-Item -ItemType Directory -Force -Path $output | Out-Null
    $stage = Join-Path $output "flutter_design-$version"
    $archive = Join-Path $output "flutter_design-$version.zip"

    Remove-OutputTree -Path $stage -AllowedParent $output
    Remove-OutputTree -Path $archive -AllowedParent $output

    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    Copy-Item -LiteralPath @(
        (Join-Path $root 'CHANGELOG.md'),
        (Join-Path $root 'LICENSE'),
        (Join-Path $root 'README.md'),
        (Join-Path $root 'analysis_options.yaml'),
        (Join-Path $root 'dart_test.yaml'),
        (Join-Path $root 'pubspec.yaml')
    ) -Destination $stage
    Copy-Item -LiteralPath (Join-Path $root 'lib') -Destination $stage -Recurse
    Copy-Item -LiteralPath (Join-Path $root 'bin') -Destination $stage -Recurse
    Copy-Item -LiteralPath (Join-Path $root 'components') -Destination $stage -Recurse
    $queryToolTarget = Join-Path $stage 'tool'
    New-Item -ItemType Directory -Force -Path $queryToolTarget | Out-Null
    Copy-Item -LiteralPath (Join-Path $root 'tool/flutter_design_component_query.dart') -Destination $queryToolTarget

    # Only the consumer updater wrapper ships with the package; the build and
    # deployment command directory stays out of the archive.
    $commandTarget = Join-Path $stage 'command'
    New-Item -ItemType Directory -Force -Path $commandTarget | Out-Null
    Copy-Item -LiteralPath @(
        (Join-Path $root 'command/Update-FlutterDesign.ps1'),
        (Join-Path $root 'command/Update-FlutterDesign.cmd'),
        (Join-Path $root 'command/FlutterDesign.ActiveSource.ps1')
    ) -Destination $commandTarget

    # The Windows native plugin ships as source so a consumer can add it as a
    # local path dependency and receive native updates without copying the
    # runner. Generated pub caches and SDK links are never copied: the plugin
    # checkout may carry .dart_tool, build, pubspec.lock or a junction into the
    # Flutter SDK's ephemeral plugin cache.
    $pluginSource = Join-Path $root 'plugin/flutter_design_windows'
    if (-not (Test-Path -LiteralPath (Join-Path $pluginSource 'pubspec.yaml') -PathType Leaf)) {
        throw "Windows native plugin source is missing: $pluginSource"
    }
    $pluginTarget = Join-Path $stage 'plugin/flutter_design_windows'
    New-Item -ItemType Directory -Force -Path $pluginTarget | Out-Null
    Copy-Item -LiteralPath (Join-Path $pluginSource 'pubspec.yaml') -Destination $pluginTarget
    foreach ($pluginDirectory in @('lib', 'windows')) {
        $pluginDirectorySource = Join-Path $pluginSource $pluginDirectory
        if (-not (Test-Path -LiteralPath $pluginDirectorySource -PathType Container)) { continue }
        $pluginDirectoryTarget = Join-Path $pluginTarget $pluginDirectory
        foreach ($pluginFile in Get-ChildItem -LiteralPath $pluginDirectorySource -Recurse -File -Force) {
            if ($pluginFile.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            $relative = $pluginFile.FullName.Substring($pluginDirectorySource.Length).TrimStart('\')
            if ($relative -match '(?i)(^|\\)(\.dart_tool|build|ephemeral)(\\|$)') { continue }
            $target = Join-Path $pluginDirectoryTarget $relative
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
            Copy-Item -LiteralPath $pluginFile.FullName -Destination $target
        }
    }

    # The package pubspec also references the maintained WebView forks and the
    # flutter_design_glass path package. Use the template's source inventory to
    # carry their runtime files and licenses without copying examples, generated
    # caches or SDK links from the checkout.
    $skillSource = Join-Path $root 'skill-package/flutter-app-design'
    $packageManifest = Get-Content -LiteralPath (Join-Path $skillSource 'standard_template_manifest.json') -Raw | ConvertFrom-Json
    $managedPluginEntries = @($packageManifest.files | Where-Object {
        $_.target.StartsWith('plugin/vendor/') -or $_.target.StartsWith('plugin/flutter_design_glass/')
    })
    foreach ($entry in $managedPluginEntries) {
        $source = Join-Path $root $entry.target
        $target = Join-Path $stage $entry.target
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
        Copy-Item -LiteralPath $source -Destination $target
    }
    Write-Output "PACKAGE_MANAGED_PLUGIN_SOURCES=$($managedPluginEntries.Count)"

    $skillTarget = Join-Path $stage 'skill-package/flutter-app-design'
    New-Item -ItemType Directory -Force -Path $skillTarget | Out-Null
    Copy-Item -LiteralPath @(
        (Join-Path $skillSource 'SKILL.md'),
        (Join-Path $skillSource 'component_index.json'),
        (Join-Path $skillSource 'standard_template_manifest.json')
    ) -Destination $skillTarget
        foreach ($directory in @('assets', 'references', 'scripts', 'tools')) {
        Copy-Item -LiteralPath (Join-Path $skillSource $directory) -Destination $skillTarget -Recurse
    }

    # The canonical template archive is the only source for the initialized
    # template directory: the physical template folder carries the Windows SDK's
    # generated `windows/flutter/ephemeral/.plugin_symlinks` cache, and packing
    # those symlink targets would ship SDK cache inside the package. Extract the
    # canonical archive instead and keep the archive itself alongside it. Any
    # other entry under templates/ is copied untouched.
    $templatesSource = Join-Path $skillSource 'templates'
    $templatesTarget = Join-Path $skillTarget 'templates'
    New-Item -ItemType Directory -Force -Path $templatesTarget | Out-Null
    foreach ($templateEntry in Get-ChildItem -LiteralPath $templatesSource -Force) {
        if ($templateEntry.Name -ieq 'initialized_blank_flutter') { continue }
        Copy-Item -LiteralPath $templateEntry.FullName -Destination $templatesTarget -Recurse
    }
    $templateArchive = Join-Path $templatesSource 'initialized_blank_flutter.zip'
    if (-not (Test-Path -LiteralPath $templateArchive -PathType Leaf)) {
        throw "Canonical initialized template archive is missing: $templateArchive"
    }
    Copy-Item -LiteralPath $templateArchive -Destination $templatesTarget
    $templateStage = Join-Path $templatesTarget 'initialized_blank_flutter'
    New-Item -ItemType Directory -Force -Path $templateStage | Out-Null
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $templateZip = [IO.Compression.ZipFile]::OpenRead($templateArchive)
    try {
        foreach ($zipEntry in $templateZip.Entries) {
            $relative = $zipEntry.FullName.Replace('/', '\')
            if ([string]::IsNullOrWhiteSpace($relative) -or $relative.EndsWith('\')) { continue }
            if ($relative -match '(?i)(^|\\)windows\\flutter\\ephemeral(\\|$)' -or $relative -match '(?i)\.plugin_symlinks') { continue }
            $target = Join-Path $templateStage $relative
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
            [IO.Compression.ZipFileExtensions]::ExtractToFile($zipEntry, $target, $true)
        }
    } finally {
        $templateZip.Dispose()
    }
    $leakedTemplatePaths = @(Get-ChildItem -LiteralPath $templateStage -Recurse -Force | Where-Object { $_.FullName -match '(?i)ephemeral|\.plugin_symlinks' })
    if ($leakedTemplatePaths.Count -gt 0) {
        throw "Package template staging still contains generated SDK paths: $($leakedTemplatePaths.Count) entries."
    }

    Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $archive -CompressionLevel Optimal
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $packageZip = [IO.Compression.ZipFile]::OpenRead($archive)
    try {
        $requiredEntries = @(
            'pubspec.yaml',
            'bin/flutter_design_update.dart',
            'bin/src/flutter_design_updater.dart',
            'command/Update-FlutterDesign.ps1',
            'command/Update-FlutterDesign.cmd',
            'command/FlutterDesign.ActiveSource.ps1',
            'plugin/flutter_design_windows/pubspec.yaml',
            'plugin/flutter_design_windows/windows/CMakeLists.txt',
            'plugin/flutter_design_windows/windows/flutter_design_windows_plugin.cpp',
            'plugin/flutter_design_windows/windows/flutter_design_windows_plugin_c_api.cpp',
            'plugin/flutter_design_windows/windows/window_chrome_host.cpp',
            'plugin/flutter_design_windows/windows/open_with_bridge.cpp',
            'plugin/flutter_design_windows/windows/dynamic_island_message_bridge.cpp',
            'plugin/flutter_design_glass/pubspec.yaml',
            'plugin/flutter_design_glass/lib/flutter_design_glass.dart',
            'plugin/flutter_design_glass/shaders/flutter_design_glass.frag',
            'plugin/flutter_design_glass/LICENSE',
            'skill-package/flutter-app-design/standard_template_manifest.json',
            'skill-package/flutter-app-design/templates/initialized_blank_flutter.zip'
        )
        $entryNames = @($packageZip.Entries | ForEach-Object FullName)
        foreach ($required in $requiredEntries) {
            if ($entryNames -notcontains $required) {
                throw "Package archive is missing $required"
            }
        }
        $generated = @($entryNames | Where-Object { $_ -match '(?i)ephemeral|\.plugin_symlinks|\.dart_tool|plugin/flutter_design_windows/pubspec\.lock' })
        if ($generated.Count -gt 0) {
            throw "Package archive contains $($generated.Count) generated cache entries: $($generated -join ', ')"
        }

        # Cache and secret material is refused by name: generated tooling
        # directories, private keys/keystores, environment files and the real
        # signing properties. The template's documented `release.properties.example`
        # placeholder stays allowed because it carries no secret.
        $forbiddenEntry = '(?i)(^|/)(\.dart_tool|build|\.git|\.github|\.tmp|node_modules|ephemeral|\.plugin_symlinks)(/|$)|(?i)(^|/)plugin/flutter_design_windows/pubspec\.lock$|(?i)\.(log|jks|keystore|pem|key|pfx|p12|env)$|(?i)(^|/)(secrets?|credentials?)(/|$)|(?i)(^|/)\.env($|\.)|(?i)(^|/)release\.properties$|(?i)(^|/)(INSTRUCTION\.md|UPLOAD\.md|upload\.ps1|upload\.cmd)$'
        $forbidden = @($entryNames | Where-Object { $_ -match $forbiddenEntry })
        if ($forbidden.Count -gt 0) {
            throw "Package archive contains $($forbidden.Count) cache/secret entries: $($forbidden -join ', ')"
        }

        # Root/asset parity: every archive entry has to equal the canonical
        # source it was staged from, so a stale or hand-edited ZIP cannot pass.
        # Template files are compared against the canonical template archive,
        # because the physical template folder carries the Windows SDK's
        # generated symlink cache and is never the packed source. Comparison is
        # byte-for-byte on size and content; no hashes are used.
        $templatePrefix = 'skill-package/flutter-app-design/templates/initialized_blank_flutter/'
        $templateZipPath = Join-Path $root 'skill-package/flutter-app-design/templates/initialized_blank_flutter.zip'
        $templateZip = [IO.Compression.ZipFile]::OpenRead($templateZipPath)
        try {
            $templateEntries = @{}
            foreach ($templateEntry in $templateZip.Entries) {
                if ([string]::IsNullOrWhiteSpace($templateEntry.Name)) { continue }
                $templateEntries[$templateEntry.FullName.Replace('\', '/')] = $templateEntry
            }
            $templateForbidden = @($templateEntries.Keys | Where-Object { $_ -match '(?i)\.(jks|keystore|pem|key|pfx|p12)$|(?i)(^|/)release\.properties$|(?i)(^|/)\.env($|\.)' })
            if ($templateForbidden.Count -gt 0) {
                throw "Canonical template archive carries $($templateForbidden.Count) signing/secret entries: $($templateForbidden -join ', ')"
            }

            $checked = 0
            foreach ($packageEntry in $packageZip.Entries) {
                if ([string]::IsNullOrWhiteSpace($packageEntry.Name)) { continue }
                $relative = $packageEntry.FullName.Replace('\', '/')
                if ($relative.StartsWith($templatePrefix, [StringComparison]::Ordinal)) {
                    $templateRelative = $relative.Substring($templatePrefix.Length)
                    if (-not $templateEntries.ContainsKey($templateRelative)) {
                        throw "Package archive carries a template file absent from the canonical template archive: $relative"
                    }
                    $expected = Get-ZipEntryBytes -Entry $templateEntries[$templateRelative]
                } else {
                    $rootPath = Join-Path $root ($relative.Replace('/', '\'))
                    if (-not (Test-Path -LiteralPath $rootPath -PathType Leaf)) {
                        throw "Package archive carries a file absent from the source root: $relative"
                    }
                    $expected = [IO.File]::ReadAllBytes($rootPath)
                }
                $actual = Get-ZipEntryBytes -Entry $packageEntry
                Assert-ByteEqual -Expected $expected -Actual $actual -Label $relative
                $checked++
            }
            if ($checked -eq 0) { throw 'Package archive parity checked no files.' }
            Write-Output "PACKAGE_PARITY_FILES=$checked"
        } finally {
            $templateZip.Dispose()
        }
    } finally {
        $packageZip.Dispose()
    }
    $item = Get-Item -LiteralPath $archive
    $script:PackageVersion = $version
    $script:PackageArchivePath = $item.FullName
    Write-Output "PACKAGE_ARCHIVE=$($item.FullName)"
    Write-Output "PACKAGE_ARCHIVE_BYTES=$($item.Length)"
}

# Proves the real distribution path: a disposable consumer built from the
# tracked fixture points flutter_design at the EXTRACTED produced ZIP, resolves
# dependencies, analyzes, and runs the public smoke tests. Because the consumer
# never sees the source tree, a passing run means the ZIP is self-contained and
# carries the native plugin transitively. The tracked fixture is only read.
function Test-PackageArchiveConsumption {
    param(
        [Parameter(Mandatory)][string]$ArchivePath,
        [Parameter(Mandatory)][string]$Version
    )

    $fixture = Join-Path $root 'tool/package_consumer_smoke'
    $buildRoot = Join-Path $root 'build'
    $outputRoot = Join-Path $buildRoot 'package-consumer'
    $extract = Join-Path $outputRoot 'package'
    $work = Join-Path $outputRoot 'consumer'

    if (-not (Test-Path -LiteralPath $ArchivePath -PathType Leaf)) {
        throw "The produced package archive is missing: $ArchivePath"
    }

    Remove-OutputTree -Path $outputRoot -AllowedParent $buildRoot
    New-Item -ItemType Directory -Force -Path $extract, $work | Out-Null

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($ArchivePath, $extract)
    $extractedVersion = [regex]::Match(
        (Get-Content -LiteralPath (Join-Path $extract 'pubspec.yaml') -Raw),
        '(?m)^version:\s*(?<version>\S+)\s*$'
    ).Groups['version'].Value
    if ($extractedVersion -ne $Version) {
        throw "The extracted archive reports version '$extractedVersion', expected '$Version'."
    }
    Write-Output "PACKAGE_CONSUMER_EXTRACT=$extract"

    $fixtureBefore = @(Get-FixtureState -Path $fixture)
    foreach ($item in @('pubspec.yaml', 'pubspec.lock', 'lib', 'test')) {
        $source = Join-Path $fixture $item
        if (-not (Test-Path -LiteralPath $source)) { throw "The consumer fixture is missing $item." }
        Copy-Item -LiteralPath $source -Destination $work -Recurse -Force
    }
    $consumerPubspec = Join-Path $work 'pubspec.yaml'
    $pubspecText = Get-Content -LiteralPath $consumerPubspec -Raw
    if ($pubspecText -match 'flutter_design_windows') {
        throw 'The consumer fixture declares the native plugin directly; the ZIP-consumption claim is void.'
    }
    if ($pubspecText -match 'flutter_design_glass') {
        throw 'The consumer fixture declares flutter_design_glass directly; the ZIP-consumption claim is void.'
    }
    if ($pubspecText -notmatch 'flutter_design:\s*\r?\n\s*path:\s*\.\./\.\.') {
        throw 'The consumer fixture does not depend on flutter_design by the expected relative path.'
    }
    $relativePackage = [IO.Path]::GetRelativePath($work, $extract).Replace('\', '/')
    $rewritten = [regex]::Replace($pubspecText, '(flutter_design:\s*\r?\n\s*path:\s*)\.\./\.\.', "`${1}$relativePackage")
    [IO.File]::WriteAllText($consumerPubspec, $rewritten)
    if ((Get-Content -LiteralPath $consumerPubspec -Raw) -notmatch [regex]::Escape($relativePackage)) {
        throw 'The disposable consumer does not point flutter_design at the extracted archive.'
    }
    Write-Output "PACKAGE_CONSUMER_PATH=$relativePackage"

    try {
        Push-Location $work
        try {
            # A real Flutter host makes pub generate the Windows plugin graph.
            # The tracked fixture and source checkout remain untouched.
            Invoke-Step 'package-consumer-create-host' {
                & $flutter create --platforms=windows --project-name flutter_design_consumer_smoke .
            }
            Invoke-Step 'package-consumer-pub-get' { & $flutter pub get }
            Invoke-Step 'package-consumer-analyze' { & $flutter analyze --no-pub }
            Invoke-Step 'package-consumer-component-query' {
                $queryLines = @(& dart run flutter_design:flutter_design_components AppMotionEffects AppResponsiveGrid)
                if ($LASTEXITCODE -ne 0) { throw 'The extracted package component CLI failed.' }
                $query = ($queryLines -join "`n") | ConvertFrom-Json -Depth 64
                if ($query.mode -ne 'query' -or $query.componentCount -ne 2 -or
                    @($query.components[0].requirements).Count -eq 0) {
                    throw 'The extracted package did not return the requested component requirements.'
                }
                Write-Output "PACKAGE_CONSUMER_QUERY=version$($query.version); components=$($query.componentCount); requirements=present"
                $global:LASTEXITCODE = 0
            }

            # The plugin has to resolve inside the extracted archive: that is the
            # proof the ZIP delivers the native plugin itself instead of reaching
            # back into the source checkout.
            $pluginsDepsPath = Join-Path $work '.flutter-plugins-dependencies'
            if (-not (Test-Path -LiteralPath $pluginsDepsPath -PathType Leaf)) {
                throw 'flutter pub get did not generate .flutter-plugins-dependencies for the extracted consumer.'
            }
            $pluginsDeps = Get-Content -LiteralPath $pluginsDepsPath -Raw | ConvertFrom-Json
            $transitive = @(@($pluginsDeps.plugins.windows) | Where-Object { $_.name -eq 'flutter_design_windows' })
            if ($transitive.Count -ne 1) {
                throw 'The extracted archive does not deliver flutter_design_windows transitively.'
            }
            $resolvedPlugin = [IO.Path]::GetFullPath($transitive[0].path).TrimEnd([char]92)
            $extractFull = [IO.Path]::GetFullPath($extract).TrimEnd([char]92)
            if (-not $resolvedPlugin.StartsWith($extractFull + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
                throw "flutter_design_windows resolved outside the extracted archive: $resolvedPlugin"
            }
            Write-Output "PACKAGE_CONSUMER_PLUGIN=$resolvedPlugin"

            # flutter_design_glass is a path package too: its resolved root must
            # live inside the extracted archive, not in the source checkout.
            $packageConfigPath = Join-Path $work '.dart_tool/package_config.json'
            if (-not (Test-Path -LiteralPath $packageConfigPath -PathType Leaf)) {
                throw 'flutter pub get did not generate .dart_tool/package_config.json for the extracted consumer.'
            }
            $packageConfig = Get-Content -LiteralPath $packageConfigPath -Raw | ConvertFrom-Json
            $glassPackage = @($packageConfig.packages | Where-Object { $_.name -eq 'flutter_design_glass' })
            if ($glassPackage.Count -ne 1) {
                throw 'The extracted archive does not resolve flutter_design_glass as a path package.'
            }
            $glassUri = [Uri]::UnescapeDataString([string]$glassPackage[0].rootUri)
            $glassRoot = if ([Uri]::IsWellFormedUriString($glassUri, [UriKind]::Absolute)) {
                ([Uri]$glassUri).LocalPath
            } else {
                [IO.Path]::Combine((Split-Path -Parent $packageConfigPath), $glassUri)
            }
            $glassRoot = [IO.Path]::GetFullPath($glassRoot).TrimEnd([char]92)
            if (-not $glassRoot.StartsWith($extractFull + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
                throw "flutter_design_glass resolved outside the extracted archive: $glassRoot"
            }
            Write-Output "PACKAGE_CONSUMER_GLASS=$glassRoot"

            $consumerTests = Get-ChildItem -Path (Join-Path $work 'test') -Filter '*.dart' -File | Sort-Object Name
            if ($consumerTests.Count -eq 0) { throw 'The disposable consumer has no public smoke tests.' }
            foreach ($testFile in $consumerTests) {
                Invoke-Step "package-consumer-zip-test:$($testFile.Name)" {
                    Invoke-ConsumerTest $testFile.FullName
                }
            }
        } finally {
            Pop-Location
        }
    } finally {
        $fixtureAfter = @(Get-FixtureState -Path $fixture)
        $unchanged = ($fixtureBefore.Count -eq $fixtureAfter.Count) -and
            (($fixtureBefore -join "`n") -eq ($fixtureAfter -join "`n"))
        if (-not $unchanged) {
            throw 'The tracked consumer fixture changed during the ZIP-consumption run.'
        }
        Write-Output 'PACKAGE_CONSUMER_FIXTURE=UNTOUCHED'
    }

    Write-Output "PACKAGE_CONSUMER_PASS=$outputRoot"
}

Push-Location $root
try {
    Invoke-Step 'format-check' {
        dart format --output=none --set-exit-if-changed lib test tool/package_consumer_smoke
    }
        Invoke-Step 'analyze-root' { & $flutter analyze --no-pub lib test skill-package/flutter-app-design/assets }
    if (-not $SkipRootTests) {
        Invoke-Step 'test-root' {
            pwsh -NoProfile -File (Join-Path $root 'command/Invoke-FlutterClient.ps1') -Action Test
        }
    }

    Push-Location $consumer
    try {
        Invoke-Step 'consumer-pub-get' { & $flutter pub get }
        Invoke-Step 'consumer-analyze' { & $flutter analyze --no-pub }
        $consumerTests = Get-ChildItem -Path (Join-Path $consumer 'test') -Filter '*.dart' -File |
            Sort-Object Name
        foreach ($testFile in $consumerTests) {
            Invoke-Step "consumer-test:$($testFile.Name)" {
                Invoke-ConsumerTest $testFile.FullName
            }
        }
    } finally {
        Pop-Location
    }

    # `dart pub publish --dry-run` is intentionally not the gate: publish_to is
    # none and the package is distributed as a local ZIP, so pub.dev's hosted
    # path-dependency rule does not apply. The archive build plus the extracted
    # ZIP consumption run below are the canonical proof instead.
    Invoke-Step 'package-archive' { New-PackageArchive; $global:LASTEXITCODE = 0 }
    Invoke-Step 'package-consumer-zip' {
        Test-PackageArchiveConsumption -ArchivePath $script:PackageArchivePath -Version $script:PackageVersion
        $global:LASTEXITCODE = 0
    }
} finally {
    Pop-Location
}
