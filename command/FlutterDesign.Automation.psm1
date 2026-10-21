Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Active-source resolution is shared with the entry scripts; the config and the
# registered source roots live in command/FlutterDesign.ActiveSource.ps1.
. (Join-Path $PSScriptRoot 'FlutterDesign.ActiveSource.ps1')

$script:ContractVersion = '1.1.0'
$script:ReasoningLevels = @('low', 'medium', 'high', 'xhigh', 'max', 'ultra')
$script:ExitCodes = @{ success = 0; invalid_request = 2; unavailable_dependency = 3; execution_failed = 4; timeout = 5; internal = 10 }
$script:Actions = [ordered]@{
    Components = @{ description = 'List app-owned components, hidden standard controls, and replacement mappings.'; platforms = @('Windows', 'Android'); arguments = @() }
    Capabilities = @{ description = 'Discover the public contract and local runtime capabilities.'; platforms = @('Windows', 'Android'); arguments = @() }
    Analyze = @{ description = 'Run Flutter static analysis for the package and app.'; platforms = @('Windows', 'Android'); arguments = @() }
    Test = @{ description = 'Run the Flutter test suite, or selected test paths.'; platforms = @('Windows', 'Android'); arguments = @('testPath') }
    BuildAndroidRelease = @{ description = 'Build the configured Android release APK.'; platforms = @('Android'); arguments = @() }
    BuildAndroidReleaseSlim = @{ description = 'Build obfuscated split Android release APKs with debug symbols.'; platforms = @('Android'); arguments = @() }
    BuildWindowsDebug = @{ description = 'Build the Windows debug application.'; platforms = @('Windows'); arguments = @() }
    BuildWindowsRelease = @{ description = 'Build the Windows release application.'; platforms = @('Windows'); arguments = @() }
            BuildWebDebug = @{ description = 'Build the debug web application.'; platforms = @('Web'); arguments = @() }
    OptimizeWebFastStart = @{ description = 'Apply the idempotent Flutter Web FastStart bootstrap and optionally benchmark release JS/Wasm builds.'; platforms = @('Web'); arguments = @('targetProjectRoot', 'criticalAsset', 'benchmark') }
    BuildAllDebug = @{ description = 'Build supported debug desktop targets; Android debug packaging is intentionally excluded.'; platforms = @('Windows'); arguments = @() }
    RunWindowsDebug = @{ description = 'Build and launch the Windows debug application.'; platforms = @('Windows'); arguments = @() }
}

function ConvertTo-SafeText {
    param([AllowNull()][object]$Value)
    if ($null -eq $Value) { return '' }
    $text = [string]$Value
    foreach ($pattern in @('(?i)(authorization\s*[:=]\s*)(bearer\s+)?[^\s,;]+', '(?i)((?:api[_-]?key|token|password|secret)\s*[:=]\s*)[^\s,;]+')) {
        $text = [regex]::Replace($text, $pattern, '$1[REDACTED]')
    }
    return $text
}

function New-AutomationResult {
    param([string]$Action, [string]$RequestId, [datetime]$StartedAt, [bool]$Ok, [string]$Category, [AllowNull()][object]$Data, [AllowNull()][object]$Error)
    [pscustomobject][ordered]@{
        contractVersion = $script:ContractVersion
        requestId = $RequestId
        action = $Action
        ok = $Ok
        exitCode = [int]$script:ExitCodes[$Category]
        category = $Category
        startedAt = $StartedAt.ToUniversalTime().ToString('o')
        durationMs = [math]::Max(0, [int]([datetime]::UtcNow - $StartedAt.ToUniversalTime()).TotalMilliseconds)
        data = $Data
        error = $Error
    }
}

function New-AutomationError {
    param([string]$Code, [string]$Message, [AllowNull()][object]$Details = $null)
    [pscustomobject][ordered]@{ code = $Code; message = ConvertTo-SafeText $Message; details = $Details }
}

function Assert-Leaf {
    param([string]$Path, [string]$Label)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw [System.IO.FileNotFoundException]::new("$Label is missing: $Path", $Path) }
}

function Assert-Directory {
    param([string]$Path, [string]$Label)
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) { throw [System.IO.DirectoryNotFoundException]::new("$Label is missing: $Path") }
}

function Get-AutomationContext {
    param([string]$ProjectRoot)
    # The registered active source decides which checkout the command entry runs
    # in. Only registered source roots are redirected, so an explicit consumer
    # project keeps its own path.
    $activeProject = Resolve-FlutterDesignActiveSourceRoot -ModuleRoot (Split-Path -Parent $PSScriptRoot) -ProjectRoot $ProjectRoot
    $resolvedProject = (Resolve-Path -LiteralPath $activeProject).Path
    $workspaceRoot = [regex]::Match($resolvedProject, '(?i)^[DH]:\\vibecoding(?=\\project\\)').Value
    $sdkRoot = Join-Path $workspaceRoot 'sdk'
    [pscustomobject]@{ ProjectRoot = $resolvedProject; WorkspaceRoot = $workspaceRoot; SdkRoot = $sdkRoot; Flutter = Join-Path $sdkRoot 'flutter\bin\flutter.bat' }
}

function Initialize-PortableWindowsToolchain {
    param([object]$Context)
    $sdkRoot = $Context.SdkRoot
            $vsRoot = Join-Path $sdkRoot 'visual-studio-build-tools-vs2022'

    $windowsSdkRoot = Join-Path $sdkRoot 'windows-sdk'
    $portableProgramFilesX86 = Join-Path $sdkRoot 'program-files-x86'
    $vswhere = Join-Path $portableProgramFilesX86 'Microsoft Visual Studio\Installer\vswhere.exe'
                $msbuild = Join-Path $vsRoot 'MSBuild\Current\Bin\MSBuild.exe'

    if ([string]::IsNullOrWhiteSpace($env:SystemDrive)) { $env:SystemDrive = 'C:' }
    if ([string]::IsNullOrWhiteSpace($env:ProgramData)) { $env:ProgramData = 'C:\ProgramData' }
    if ([string]::IsNullOrWhiteSpace($env:ALLUSERSPROFILE)) { $env:ALLUSERSPROFILE = $env:ProgramData }
    Assert-Directory $vsRoot 'Visual Studio Build Tools'
    Assert-Directory $windowsSdkRoot 'Windows SDK'
    Assert-Leaf $vswhere 'Portable vswhere shim'
    Assert-Leaf $msbuild 'MSBuild'
    $msvc = Get-ChildItem -LiteralPath (Join-Path $vsRoot 'VC\Tools\MSVC') -Directory | Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
    $windowsSdk = Get-ChildItem -LiteralPath (Join-Path $windowsSdkRoot 'Include') -Directory | Where-Object { $_.Name -match '^\d+\.\d+\.\d+\.\d+$' } | Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
    if (-not $msvc -or -not $windowsSdk) { throw [System.IO.DirectoryNotFoundException]::new('Portable MSVC or Windows SDK layout is incomplete.') }
    $msvcBin = Join-Path $msvc.FullName 'bin\Hostx64\x64'
    $windowsSdkBin = Join-Path $windowsSdkRoot "bin\$($windowsSdk.Name)\x64"
    Assert-Leaf (Join-Path $msvcBin 'cl.exe') 'MSVC compiler'
    Assert-Leaf (Join-Path $windowsSdkBin 'rc.exe') 'Windows resource compiler'
    $cacheRoot = Join-Path $sdkRoot 'build-cache\flutter-design'
    $cache = @{ Pub = Join-Path $cacheRoot 'pub'; Temp = Join-Path $cacheRoot 'temp'; NuGet = Join-Path $cacheRoot 'nuget'; LocalAppData = Join-Path $cacheRoot 'local-app-data' }
    foreach ($path in $cache.Values) { New-Item -ItemType Directory -Force -Path $path | Out-Null }
    $fileVersion = (Get-Item -LiteralPath $msbuild).VersionInfo.FileVersion
    $match = [regex]::Match([string]$fileVersion, '^\d+\.\d+\.\d+\.\d+')
    if (-not $match.Success) { throw "MSBuild version is unavailable: $fileVersion" }
    $env:FLUTTER_DESIGN_VS_VERSION = $match.Value
    $env:VSINSTALLDIR = "$vsRoot\"
    $env:VCINSTALLDIR = "$(Join-Path $vsRoot 'VC')\"
    $env:VCToolsInstallDir = "$($msvc.FullName)\"
    $env:VCToolsVersion = $msvc.Name
    $env:WindowsSdkDir = "$windowsSdkRoot\"
    $env:WindowsSDKVersion = "$($windowsSdk.Name)\"
    $env:WindowsTargetPlatformVersion = $windowsSdk.Name
    $env:UniversalCRTSdkDir = "$windowsSdkRoot\"
    $env:UCRTVersion = $windowsSdk.Name
    [Environment]::SetEnvironmentVariable('PROGRAMFILES(X86)', $portableProgramFilesX86, 'Process')
    $env:NEKOSTAR_VS_BUILD_VERSION = $match.Value
    $env:CMAKE_GENERATOR = 'Visual Studio 17 2022'
    $env:CMAKE_GENERATOR_INSTANCE = "$vsRoot,version=$($match.Value)"
    $env:CMAKE_SYSTEM_VERSION = $windowsSdk.Name
    $env:CC = Join-Path $msvcBin 'cl.exe'
    $env:CXX = $env:CC
    $env:RC = Join-Path $windowsSdkBin 'rc.exe'
    $env:INCLUDE = @((Join-Path $msvc.FullName 'include'), (Join-Path $windowsSdkRoot "Include\$($windowsSdk.Name)\ucrt"), (Join-Path $windowsSdkRoot "Include\$($windowsSdk.Name)\shared"), (Join-Path $windowsSdkRoot "Include\$($windowsSdk.Name)\um"), (Join-Path $windowsSdkRoot "Include\$($windowsSdk.Name)\winrt"), (Join-Path $windowsSdkRoot "Include\$($windowsSdk.Name)\cppwinrt")) -join ';'
    $env:LIB = @((Join-Path $msvc.FullName 'lib\x64'), (Join-Path $windowsSdkRoot "Lib\$($windowsSdk.Name)\ucrt\x64"), (Join-Path $windowsSdkRoot "Lib\$($windowsSdk.Name)\um\x64")) -join ';'
    $env:PUB_CACHE = $cache.Pub
    $env:NUGET_PACKAGES = $cache.NuGet
    $env:TEMP = $cache.Temp
        $env:TMP = $cache.Temp

    $env:LOCALAPPDATA = $cache.LocalAppData
        $preferredPath = @($msvcBin, $windowsSdkBin, (Split-Path -Parent $msbuild), (Join-Path $vsRoot 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin'), (Join-Path $vsRoot 'Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja'), (Join-Path $sdkRoot 'flutter\bin'), (Join-Path $sdkRoot 'nuget'))
    $env:PATH = (@($preferredPath) + @($env:PATH -split ';') | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Unique) -join ';'
    [pscustomobject]@{ visualStudio = $vsRoot; windowsSdk = $windowsSdkRoot; windowsSdkVersion = $windowsSdk.Name; msvc = $msvc.FullName; cacheRoot = $cacheRoot }
}

function Invoke-BoundedProcess {
    param([string]$FilePath, [string[]]$ArgumentList, [string]$WorkingDirectory, [int]$TimeoutSeconds)
    Assert-Leaf $FilePath 'Executable'
    $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $FilePath
    $startInfo.WorkingDirectory = $WorkingDirectory
    $startInfo.UseShellExecute = $false
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $startInfo.CreateNoWindow = $true
    foreach ($argument in $ArgumentList) { [void]$startInfo.ArgumentList.Add([string]$argument) }
    $process = [System.Diagnostics.Process]::new()
    $process.StartInfo = $startInfo
    if (-not $process.Start()) { throw "Could not start $FilePath." }
    $stdoutTask = $process.StandardOutput.ReadToEndAsync()
    $stderrTask = $process.StandardError.ReadToEndAsync()
    if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
        try { $process.Kill($true) } catch {}
        throw [System.TimeoutException]::new("Process timed out after $TimeoutSeconds seconds.")
    }
            [pscustomobject]@{ processExitCode = $process.ExitCode; stdout = ConvertTo-SafeText $stdoutTask.GetAwaiter().GetResult(); stderr = ConvertTo-SafeText $stderrTask.GetAwaiter().GetResult() }
}

function Invoke-PortableWindowsNinjaBuild {
    param(
        [object]$Context,
        [object]$Toolchain,
        [ValidateSet('Debug', 'Release')][string]$BuildMode,
        [datetime]$Deadline
    )

    $cmake = Join-Path $Toolchain.visualStudio 'Common7\\IDE\\CommonExtensions\\Microsoft\\CMake\\CMake\\bin\\cmake.exe'
    $ninja = Join-Path $Toolchain.visualStudio 'Common7\\IDE\\CommonExtensions\\Microsoft\\CMake\\Ninja\\ninja.exe'
    Assert-Leaf $cmake 'Portable CMake'
    Assert-Leaf $ninja 'Portable Ninja'

    $buildDir = Join-Path $Context.ProjectRoot ("build\\windows\\ninja-x64-{0}" -f $BuildMode.ToLowerInvariant())
    New-Item -ItemType Directory -Force -Path $buildDir | Out-Null

    $configure = Invoke-BoundedProcess -FilePath $cmake -ArgumentList @(
        '-S', (Join-Path $Context.ProjectRoot 'windows'),
        '-B', $buildDir,
        '-G', 'Ninja',
        "-DCMAKE_BUILD_TYPE=$BuildMode",
        '-DFLUTTER_TARGET_PLATFORM=windows-x64',
        "-DCMAKE_MAKE_PROGRAM=$ninja"
    ) -WorkingDirectory $Context.ProjectRoot -TimeoutSeconds (Get-RemainingTimeoutSeconds -Deadline $Deadline)
    if ($configure.processExitCode -ne 0) {
        return [pscustomobject]@{
            processExitCode = $configure.processExitCode
            stdout = @('Portable Ninja configure failed.', $configure.stdout) -join [Environment]::NewLine
            stderr = $configure.stderr
            executable = $null
            backend = 'ninja'
        }
    }

    $build = Invoke-BoundedProcess -FilePath $cmake -ArgumentList @(
        '--build', $buildDir, '--target', 'install'
    ) -WorkingDirectory $Context.ProjectRoot -TimeoutSeconds (Get-RemainingTimeoutSeconds -Deadline $Deadline)
    if ($build.processExitCode -ne 0) {
        return [pscustomobject]@{
            processExitCode = $build.processExitCode
            stdout = @(
                'Portable Ninja configure succeeded.'
                $configure.stdout
                'Portable Ninja build failed.'
                $build.stdout
            ) -join [Environment]::NewLine
            stderr = @($configure.stderr, $build.stderr) -join [Environment]::NewLine
            executable = $null
            backend = 'ninja'
        }
    }

    $sourceBundle = Join-Path $buildDir 'runner'
    $executable = Join-Path $sourceBundle 'flutter_design.exe'
    Assert-Leaf $executable 'Portable Ninja Windows executable'

    $canonicalBundle = [IO.Path]::GetFullPath((Join-Path $Context.ProjectRoot ("build\\windows\\x64\\runner\\$BuildMode")))
    $resolvedRoot = [IO.Path]::GetFullPath($Context.ProjectRoot).TrimEnd('\') + '\'
    if (-not $canonicalBundle.StartsWith($resolvedRoot, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Windows build output must remain inside the project.'
    }
    if (Test-Path -LiteralPath $canonicalBundle) {
        Remove-Item -LiteralPath $canonicalBundle -Recurse -Force
    }
    New-Item -ItemType Directory -Force -Path $canonicalBundle | Out-Null
    Copy-Item -Path (Join-Path $sourceBundle '*') -Destination $canonicalBundle -Recurse -Force
    $canonicalExecutable = Join-Path $canonicalBundle 'flutter_design.exe'
    Assert-Leaf $canonicalExecutable 'Canonical Windows executable'

    [pscustomobject]@{
        processExitCode = 0
        stdout = @(
            'Portable Ninja fallback selected because the Visual Studio generator is unavailable.'
            $configure.stdout
            $build.stdout
            'WINDOWS_BUILD_BACKEND=ninja'
            "WINDOWS_BUILD_EXECUTABLE=$canonicalExecutable"
        ) -join [Environment]::NewLine
        stderr = @($configure.stderr, $build.stderr) -join [Environment]::NewLine
        executable = $canonicalExecutable
        backend = 'ninja'
    }
}

function Get-FailedFlutterTestPaths {

    param([string]$Output, [string]$ProjectRoot)
    if ([string]::IsNullOrWhiteSpace($Output)) { return @() }
    $paths = [System.Collections.Generic.List[string]]::new()
    $inFailingTests = $false
    foreach ($line in ($Output -split '\r?\n')) {
        if ($line -match '^Failing tests:\s*$') {
            $inFailingTests = $true
            continue
        }
        $failureLine = $line -match 'Failed to load|did not complete|\[E\]'
        if (-not $failureLine -and -not ($inFailingTests -and $line -match '^\s+.*test[\\/].*\.dart')) {
            if ($inFailingTests -and -not [string]::IsNullOrWhiteSpace($line)) { $inFailingTests = $false }
            continue
        }
        $match = [regex]::Match($line, '(?i)(test[\\/][^:\r\n"]+?\.dart)')
        if (-not $match.Success) { continue }
        $relative = $match.Groups[1].Value.Replace('\\', '/')
        if (-not $paths.Contains($relative) -and (Test-Path -LiteralPath (Join-Path $ProjectRoot $relative) -PathType Leaf)) {
            $paths.Add($relative)
        }
    }
    return @($paths)
}

function Get-RemainingTimeoutSeconds {
    param([datetime]$Deadline)
    $remaining = [int][math]::Ceiling(($Deadline - [datetime]::UtcNow).TotalSeconds)
    if ($remaining -lt 1) { throw [System.TimeoutException]::new('The action timeout budget was exhausted.') }
    return $remaining
}

function Get-ModelCapabilities {
    $command = Get-Command codex -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $command) { return [pscustomobject]@{ available = $false; executable = $null; version = $null; models = @(); modelSelection = $false; reasoningSelection = $false; reasoningTransport = $null; probe = 'codex executable not found' } }
    $version = $null
    $help = ''
    try {
        $probe = Invoke-BoundedProcess -FilePath $command.Source -ArgumentList @('--version') -WorkingDirectory (Get-Location).Path -TimeoutSeconds 10
        if ($probe.processExitCode -eq 0) { $version = $probe.stdout.Trim() }
        $helpProbe = Invoke-BoundedProcess -FilePath $command.Source -ArgumentList @('exec', '--help') -WorkingDirectory (Get-Location).Path -TimeoutSeconds 10
        $help = $helpProbe.stdout + [Environment]::NewLine + $helpProbe.stderr
    } catch {
        return [pscustomobject]@{ available = $true; executable = $command.Source; version = $version; models = @(); modelSelection = $false; reasoningSelection = $false; reasoningTransport = $null; probe = ConvertTo-SafeText $_.Exception.Message }
    }
    $models = @()
    try {
        $modelsProbe = Invoke-BoundedProcess -FilePath $command.Source -ArgumentList @('models', 'list', '--json') -WorkingDirectory (Get-Location).Path -TimeoutSeconds 10
        if ($modelsProbe.processExitCode -eq 0 -and $modelsProbe.stdout.Trim()) {
            $parsed = $modelsProbe.stdout | ConvertFrom-Json -Depth 16
            $models = @($parsed | ForEach-Object { if ($_ -is [string]) { $_ } elseif ($_.id) { [string]$_.id } elseif ($_.name) { [string]$_.name } } | Where-Object { $_ } | Select-Object -Unique)
        }
    } catch {}
        $configSelection = [bool]($help -match '(?m)(?:^|\s)(?:-c|--config)(?:\s|,|=)')
    [pscustomobject]@{ available = $true; executable = $command.Source; version = $version; models = $models; modelSelection = [bool]($help -match '(?m)(?:^|\s)--model(?:\s|,|=)'); reasoningSelection = [bool]($configSelection -or $help -match 'model_reasoning_effort|reasoning'); reasoningTransport = if ($configSelection) { 'config:model_reasoning_effort' } elseif ($help -match 'reasoning') { 'native' } else { $null }; probe = 'runtime' }
}

function Get-FlutterDesignCapabilities {
    param([string]$ProjectRoot)
    $context = Get-AutomationContext $ProjectRoot
    $flutterAvailable = Test-Path -LiteralPath $context.Flutter -PathType Leaf
    $flutterVersion = $null
    if ($flutterAvailable) {
        try {
            $probe = Invoke-BoundedProcess -FilePath $context.Flutter -ArgumentList @('--version', '--machine') -WorkingDirectory $context.ProjectRoot -TimeoutSeconds 20
            if ($probe.processExitCode -eq 0 -and $probe.stdout.Trim()) { $flutterVersion = ($probe.stdout | ConvertFrom-Json).frameworkVersion }
        } catch {}
    }
    [pscustomobject][ordered]@{
        contractVersion = $script:ContractVersion
        schema = 'command/flutter-design-contract.json'
        actions = @($script:Actions.GetEnumerator() | ForEach-Object { [pscustomobject]@{ name = $_.Key; description = $_.Value.description; platforms = @($_.Value.platforms); arguments = @($_.Value.arguments) } })
        transports = @('cli-json', 'mcp-stdio')
        errors = [pscustomobject]$script:ExitCodes
        runtime = [pscustomobject]@{ powershell = $PSVersionTable.PSVersion.ToString(); flutter = [pscustomobject]@{ available = $flutterAvailable; executable = if ($flutterAvailable) { $context.Flutter } else { $null }; version = $flutterVersion }; model = Get-ModelCapabilities }
        reasoningLevels = @($script:ReasoningLevels)
        secrets = 'redacted from stdout, stderr, and errors'
    }
}

function Get-FlutterDesignComponents {
    param([string]$ProjectRoot)
    # component_index.json is the single source of truth for component selection;
    # this action only projects it, it never keeps a second copy of the catalog.
    $context = Get-AutomationContext $ProjectRoot
    $indexPath = Join-Path $context.ProjectRoot 'skill-package/flutter-app-design/component_index.json'
    Assert-Leaf $indexPath 'FlutterDesign component index'
    $index = Get-Content -LiteralPath $indexPath -Raw | ConvertFrom-Json -Depth 32
    $replaced = [System.Collections.Generic.List[string]]::new()
    foreach ($component in @($index.app_owned_components)) {
        $replacesProperty = $component.PSObject.Properties['replaces']
        if ($null -ne $replacesProperty) {
            foreach ($name in @($replacesProperty.Value)) {
                if (-not [string]::IsNullOrWhiteSpace([string]$name) -and -not $replaced.Contains([string]$name)) {
                    $replaced.Add([string]$name)
                }
            }
        }
    }
    foreach ($name in @($index.selection_policy.hide_replaced_material_controls)) {
        if (-not [string]::IsNullOrWhiteSpace([string]$name) -and -not $replaced.Contains([string]$name)) {
            $replaced.Add([string]$name)
        }
    }
    [pscustomobject][ordered]@{
        version = $index.version
        selectionPolicy = $index.selection_policy
        replacedStandardControls = @($replaced)
        components = @($index.app_owned_components)
    }
}

function Resolve-ActionCommand {
    param([string]$Action, [hashtable]$Arguments, [object]$Context)
    $testPath = @()
    if ($Arguments.ContainsKey('testPath')) { $testPath = @($Arguments.testPath) }
    switch ($Action) {
                'Analyze' { return ,@('flutter', @('analyze', 'lib', 'test', 'skill-package/flutter-app-design/assets')) }
        'Test' {
            if ($testPath.Count -eq 0) { return ,@('flutter', @('test', '--no-pub', '--concurrency=1')) }
            $invalid = @($testPath | Where-Object { [string]::IsNullOrWhiteSpace($_) -or [IO.Path]::IsPathRooted($_) -or $_ -match '(^|[\\/])\.\.([\\/]|$)' })
            if ($invalid.Count -gt 0) { throw [System.ArgumentException]::new('testPath must contain project-relative paths without parent traversal.') }
            return ,@('flutter', (@('test', '--no-pub', '--concurrency=1') + $testPath))
        }
        'BuildAndroidRelease' { return ,@('flutter', @('build', 'apk', '--release')) }
        'BuildAndroidReleaseSlim' { return ,@('flutter', @('build', 'apk', '--release', '--split-per-abi', '--obfuscate', "--split-debug-info=$(Join-Path $Context.ProjectRoot 'verification\android-symbols')", '--tree-shake-icons')) }
        'BuildWebDebug' { return ,@('flutter', @('build', 'web', '--debug')) }
        'BuildWindowsDebug' { return ,@('flutter', @('build', 'windows', '--debug')) }
        'BuildWindowsRelease' { return ,@('flutter', @('build', 'windows', '--release')) }
        'BuildAllDebug' { return ,@('flutter', @('build', 'windows', '--debug')) }
        'RunWindowsDebug' { return ,@('flutter', @('build', 'windows', '--debug')) }
        default { throw [System.ArgumentException]::new("Unknown action: $Action") }
    }
}

function Invoke-FlutterDesignAction {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Action, [hashtable]$Arguments = @{}, [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot), [AllowNull()][string]$RequestId = ([guid]::NewGuid().ToString('n')), [AllowNull()][string]$Model, [AllowNull()][string]$Reasoning, [AllowNull()][object]$TimeoutSeconds = 3600, [switch]$DryRun)
        $startedAt = [datetime]::UtcNow
    try {
        if ([string]::IsNullOrWhiteSpace($RequestId) -or $RequestId.Length -gt 128) { return New-AutomationResult $Action ([string]$RequestId) $startedAt $false 'invalid_request' $null (New-AutomationError 'invalid_request_id' 'requestId must contain 1 to 128 characters.' $null) }
        if (-not [string]::IsNullOrWhiteSpace($Model) -and $Model.Length -gt 128) { return New-AutomationResult $Action $RequestId $startedAt $false 'invalid_request' $null (New-AutomationError 'invalid_model' 'model must contain at most 128 characters.' $null) }
        if (-not [string]::IsNullOrWhiteSpace($Reasoning) -and $Reasoning -notin $script:ReasoningLevels) { return New-AutomationResult $Action $RequestId $startedAt $false 'invalid_request' $null (New-AutomationError 'invalid_reasoning' 'reasoning is not supported.' ([pscustomobject]@{ allowed = @($script:ReasoningLevels) })) }
        $resolvedTimeoutSeconds = 0
        if (-not [int]::TryParse([string]$TimeoutSeconds, [ref]$resolvedTimeoutSeconds) -or $resolvedTimeoutSeconds -lt 1 -or $resolvedTimeoutSeconds -gt 86400) { return New-AutomationResult $Action $RequestId $startedAt $false 'invalid_request' $null (New-AutomationError 'invalid_timeout' 'timeoutSeconds must be an integer from 1 to 86400.' $null) }
        if (-not $script:Actions.Contains($Action)) { return New-AutomationResult $Action $RequestId $startedAt $false 'invalid_request' $null (New-AutomationError 'unknown_action' "Unknown action '$Action'." ([pscustomobject]@{ allowed = @($script:Actions.Keys) })) }
        $unknownArguments = @($Arguments.Keys | Where-Object { $_ -notin @($script:Actions[$Action].arguments) })
        if ($unknownArguments.Count -gt 0) { return New-AutomationResult $Action $RequestId $startedAt $false 'invalid_request' $null (New-AutomationError 'unknown_argument' 'The action contains unsupported arguments.' ([pscustomobject]@{ names = $unknownArguments })) }
                        if ($Action -eq 'Capabilities') { return New-AutomationResult $Action $RequestId $startedAt $true 'success' (Get-FlutterDesignCapabilities -ProjectRoot $ProjectRoot) $null }
        if ($Action -eq 'Components') { return New-AutomationResult $Action $RequestId $startedAt $true 'success' (Get-FlutterDesignComponents -ProjectRoot $ProjectRoot) $null }
        $deadline = [datetime]::UtcNow.AddSeconds($resolvedTimeoutSeconds)
        $context = Get-AutomationContext $ProjectRoot
        if ($Action -eq 'OptimizeWebFastStart') {
            if (-not $Arguments.ContainsKey('targetProjectRoot') -or [string]::IsNullOrWhiteSpace([string]$Arguments.targetProjectRoot)) {
                return New-AutomationResult $Action $RequestId $startedAt $false 'invalid_request' $null (New-AutomationError 'missing_target_project_root' 'OptimizeWebFastStart requires arguments.targetProjectRoot.' $null)
            }
            $optimizer = Join-Path $context.ProjectRoot 'command\Invoke-FlutterWebFastStart.ps1'
            Assert-Leaf $optimizer 'Flutter Web FastStart CLI'
            $pwsh = (Get-Command pwsh -ErrorAction Stop | Select-Object -First 1).Source
            $targetRoot = [string]$Arguments.targetProjectRoot
            $fastArgs = [System.Collections.Generic.List[string]]::new()
            foreach ($item in @('-NoProfile', '-File', $optimizer, '-ProjectRoot', $targetRoot, '-Output', 'Json', '-TimeoutSeconds', [string]$resolvedTimeoutSeconds)) { $fastArgs.Add([string]$item) }
                                    if ($Arguments.ContainsKey('criticalAsset')) {
                $assetValues = @($Arguments.criticalAsset | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) } | ForEach-Object { [string]$_ })
                if ($assetValues.Count -gt 0) {
                    $fastArgs.Add('-CriticalAssetJson')
                    $fastArgs.Add((ConvertTo-Json -Compress -InputObject @($assetValues)))
                }
            }
            if ($Arguments.ContainsKey('benchmark') -and [bool]$Arguments.benchmark) { $fastArgs.Add('-Benchmark') }
            if ($DryRun) { $fastArgs.Add('-DryRun') }
            $data = [ordered]@{
                command = 'flutter-web-faststart'
                arguments = @($fastArgs)
                projectRoot = $targetRoot
                dryRun = [bool]$DryRun
                model = if ([string]::IsNullOrWhiteSpace($Model)) { $null } else { $Model }
                reasoning = if ([string]::IsNullOrWhiteSpace($Reasoning)) { $null } else { $Reasoning }
                modelApplied = $false
                reasoningApplied = $false
                stdout = ''
                stderr = ''
                processExitCode = $null
                toolchain = $null
                launchedProcessId = $null
            }
            $processResult = Invoke-BoundedProcess -FilePath $pwsh -ArgumentList @($fastArgs) -WorkingDirectory $context.ProjectRoot -TimeoutSeconds (Get-RemainingTimeoutSeconds -Deadline $deadline)
            $data.stdout = $processResult.stdout
            $data.stderr = $processResult.stderr
            $data.processExitCode = $processResult.processExitCode
            if ($processResult.processExitCode -ne 0) {
                return New-AutomationResult $Action $RequestId $startedAt $false 'execution_failed' ([pscustomobject]$data) (New-AutomationError 'faststart_failed' 'Flutter Web FastStart optimizer failed.' $null)
            }
            return New-AutomationResult $Action $RequestId $startedAt $true 'success' ([pscustomobject]$data) $null
        }
        $resolved = Resolve-ActionCommand -Action $Action -Arguments $Arguments -Context $context

        $programArguments = @($resolved[1])
        $data = [ordered]@{ command = [string]$resolved[0]; arguments = $programArguments; projectRoot = $context.ProjectRoot; dryRun = [bool]$DryRun; model = if ([string]::IsNullOrWhiteSpace($Model)) { $null } else { $Model }; reasoning = if ([string]::IsNullOrWhiteSpace($Reasoning)) { $null } else { $Reasoning }; modelApplied = $false; reasoningApplied = $false; stdout = ''; stderr = ''; processExitCode = $null; toolchain = $null; launchedProcessId = $null }
        if ($DryRun) { return New-AutomationResult $Action $RequestId $startedAt $true 'success' ([pscustomobject]$data) $null }
        Assert-Leaf $context.Flutter 'Flutter executable'
        if ($Action -in @('BuildWindowsDebug', 'BuildWindowsRelease', 'BuildAllDebug', 'RunWindowsDebug')) { $data.toolchain = Initialize-PortableWindowsToolchain -Context $context } else { $localAppData = Join-Path $context.SdkRoot 'build-cache\flutter-design\local-app-data'; New-Item -ItemType Directory -Force -Path $localAppData | Out-Null; $env:LOCALAPPDATA = $localAppData }
        if ($Action -eq 'BuildAndroidReleaseSlim') { New-Item -ItemType Directory -Force -Path (Join-Path $context.ProjectRoot 'verification\android-symbols') | Out-Null }
        $remainingTimeout = Get-RemainingTimeoutSeconds -Deadline $deadline
                $processResult = Invoke-BoundedProcess -FilePath $context.Flutter -ArgumentList $programArguments -WorkingDirectory $context.ProjectRoot -TimeoutSeconds $remainingTimeout
        if ($Action -in @('BuildWindowsDebug', 'BuildWindowsRelease', 'BuildAllDebug', 'RunWindowsDebug') -and $processResult.processExitCode -ne 0) {
            $windowsFailureText = @($processResult.stdout, $processResult.stderr) -join [Environment]::NewLine
            if ($windowsFailureText -match 'could not find any instance of Visual Studio|Unable to find suitable Visual Studio toolchain|error MSB8036:') {
                $primaryStdout = $processResult.stdout
                $primaryStderr = $processResult.stderr
                $buildMode = if ($Action -eq 'BuildWindowsRelease') { 'Release' } else { 'Debug' }
                $processResult = Invoke-PortableWindowsNinjaBuild -Context $context -Toolchain $data.toolchain -BuildMode $buildMode -Deadline $deadline
                $processResult.stdout = @(
                    'Primary Flutter Visual Studio generator path was unavailable; using the project portable Ninja backend.'
                    $primaryStdout
                    $processResult.stdout
                ) -join [Environment]::NewLine
                $processResult.stderr = @($primaryStderr, $processResult.stderr) -join [Environment]::NewLine
            }
        }
        $testHostFailure = $processResult.stdout -match 'did not complete|Connection closed before test suite loaded'

        if ($Action -eq 'Test' -and -not $Arguments.ContainsKey('testPath') -and $processResult.processExitCode -ne 0 -and ($processResult.processExitCode -eq 79 -or $testHostFailure)) {
            $stdoutParts = [System.Collections.Generic.List[string]]::new()
            $stderrParts = [System.Collections.Generic.List[string]]::new()
            $failedOutput = $processResult.stdout + [Environment]::NewLine + $processResult.stderr
            $failedTestPaths = @(Get-FailedFlutterTestPaths -Output $failedOutput -ProjectRoot $context.ProjectRoot)
            if ($failedTestPaths.Count -eq 0) {
                $failedTestPaths = @(Get-ChildItem -LiteralPath (Join-Path $context.ProjectRoot 'test') -Filter '*.dart' -File | Sort-Object Name | ForEach-Object { [IO.Path]::GetRelativePath($context.ProjectRoot, $_.FullName).Replace('\\', '/') })
            }
            $stdoutParts.Add("Aggregate test host failed; retrying $($failedTestPaths.Count) affected test file(s) in isolation.")
            if ($processResult.stdout) { $stdoutParts.Add($processResult.stdout) }
            if ($processResult.stderr) { $stderrParts.Add($processResult.stderr) }
            foreach ($relative in $failedTestPaths) {
                $stdoutParts.Add("TestFile: $relative")
                $remainingTimeout = Get-RemainingTimeoutSeconds -Deadline $deadline
                                $processResult = Invoke-BoundedProcess -FilePath $context.Flutter -ArgumentList @('test', '--no-pub', '--concurrency=1', $relative) -WorkingDirectory $context.ProjectRoot -TimeoutSeconds $remainingTimeout
                $isolatedHostFailure = $processResult.processExitCode -ne 0 -and (
                    $processResult.processExitCode -eq 79 -or
                    $processResult.stdout -match 'did not complete|Connection closed before test suite loaded'
                )
                if ($isolatedHostFailure) {
                    $stdoutParts.Add("Isolated test host failed for $relative; retrying once with a fresh runner.")
                    Start-Sleep -Milliseconds 250
                    $remainingTimeout = Get-RemainingTimeoutSeconds -Deadline $deadline
                    $processResult = Invoke-BoundedProcess -FilePath $context.Flutter -ArgumentList @('test', '--no-pub', '--concurrency=1', $relative) -WorkingDirectory $context.ProjectRoot -TimeoutSeconds $remainingTimeout
                }
                if ($processResult.stdout) { $stdoutParts.Add($processResult.stdout) }
                if ($processResult.stderr) { $stderrParts.Add($processResult.stderr) }
                if ($processResult.processExitCode -ne 0) { break }

            }
            $processResult.stdout = $stdoutParts -join [Environment]::NewLine
            $processResult.stderr = $stderrParts -join [Environment]::NewLine
        }

        $data.stdout = $processResult.stdout; $data.stderr = $processResult.stderr; $data.processExitCode = $processResult.processExitCode
        if ($processResult.processExitCode -ne 0) { return New-AutomationResult $Action $RequestId $startedAt $false 'execution_failed' ([pscustomobject]$data) (New-AutomationError 'flutter_failed' "Flutter exited with code $($processResult.processExitCode)." $null) }

        if ($Action -in @('BuildWindowsDebug', 'BuildWindowsRelease', 'BuildAllDebug', 'RunWindowsDebug')) {
            $buildMode = if ($Action -eq 'BuildWindowsRelease') { 'Release' } else { 'Debug' }
            $executable = Join-Path $context.ProjectRoot "build\windows\x64\runner\$buildMode\flutter_design.exe"
            Assert-Leaf $executable 'Windows executable'
            $shortcutScript = Join-Path $PSScriptRoot 'Update-FlutterDesignShortcut.ps1'
            Assert-Leaf $shortcutScript 'FlutterDesign shortcut updater'
            $null = & $shortcutScript -ExecutablePath $executable
        }
        if ($Action -eq 'RunWindowsDebug') { $data.launchedProcessId = (Start-Process -FilePath $executable -WindowStyle Normal -PassThru).Id }
        return New-AutomationResult $Action $RequestId $startedAt $true 'success' ([pscustomobject]$data) $null
    } catch [System.ArgumentException] {
        return New-AutomationResult $Action $RequestId $startedAt $false 'invalid_request' $null (New-AutomationError 'invalid_argument' $_.Exception.Message $null)
    } catch [System.IO.FileNotFoundException], [System.IO.DirectoryNotFoundException] {
        return New-AutomationResult $Action $RequestId $startedAt $false 'unavailable_dependency' $null (New-AutomationError 'dependency_missing' $_.Exception.Message $null)
    } catch [System.TimeoutException] {
        return New-AutomationResult $Action $RequestId $startedAt $false 'timeout' $null (New-AutomationError 'process_timeout' $_.Exception.Message $null)
    } catch {
        return New-AutomationResult $Action $RequestId $startedAt $false 'internal' $null (New-AutomationError 'internal_error' $_.Exception.Message $null)
    }
}

function ConvertTo-FlutterDesignJson {
    param([Parameter(ValueFromPipeline)][object]$InputObject, [int]$Depth = 16)
    process { $InputObject | ConvertTo-Json -Depth $Depth -Compress }
}

Export-ModuleMember -Function Get-FlutterDesignCapabilities, Invoke-FlutterDesignAction, ConvertTo-FlutterDesignJson
