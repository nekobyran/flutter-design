param(
    [Parameter(Mandatory = $true)]
            [ValidateSet('Analyze', 'Test', 'BuildAndroidRelease', 'BuildAndroidReleaseSlim', 'BuildWindowsDebug', 'BuildWindowsRelease', 'BuildWebDebug', 'BuildAllDebug', 'RunWindowsDebug')]
    [string]$Action
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$workspaceRoot = Split-Path -Parent (Split-Path -Parent $projectRoot)
$sdkRoot = Join-Path $workspaceRoot 'sdk'
$flutter = Join-Path $sdkRoot 'flutter\bin\flutter.bat'

function Assert-Leaf([string]$Path, [string]$Label) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "$Label is missing: $Path"
    }
}

function Assert-Directory([string]$Path, [string]$Label) {
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
        throw "$Label is missing: $Path"
    }
}

function Initialize-PortableWindowsToolchain {
    $vsRoot = Join-Path $sdkRoot 'visual-studio-build-tools-complete'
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

    $msvc = Get-ChildItem -LiteralPath (Join-Path $vsRoot 'VC\Tools\MSVC') -Directory |
        Sort-Object { [version]$_.Name } -Descending |
        Select-Object -First 1
    $windowsSdk = Get-ChildItem -LiteralPath (Join-Path $windowsSdkRoot 'Include') -Directory |
        Where-Object { $_.Name -match '^\d+\.\d+\.\d+\.\d+$' } |
        Sort-Object { [version]$_.Name } -Descending |
        Select-Object -First 1
    if (-not $msvc -or -not $windowsSdk) {
        throw 'Portable MSVC or Windows SDK layout is incomplete.'
    }

    $msvcBin = Join-Path $msvc.FullName 'bin\Hostx64\x64'
    $windowsSdkBin = Join-Path $windowsSdkRoot "bin\$($windowsSdk.Name)\x64"
    Assert-Leaf (Join-Path $msvcBin 'cl.exe') 'MSVC compiler'
    Assert-Leaf (Join-Path $windowsSdkBin 'rc.exe') 'Windows resource compiler'

    $cacheRoot = Join-Path $sdkRoot 'build-cache\flutter-design'
    $cache = @{
        Pub = Join-Path $cacheRoot 'pub'
        Temp = Join-Path $cacheRoot 'temp'
        NuGet = Join-Path $cacheRoot 'nuget'
        Home = Join-Path $cacheRoot 'home'
    }
    foreach ($path in $cache.Values) {
        New-Item -ItemType Directory -Force -Path $path | Out-Null
    }

    $fileVersion = (Get-Item -LiteralPath $msbuild).VersionInfo.FileVersion
    $match = [regex]::Match([string]$fileVersion, '^\d+\.\d+\.\d+\.\d+')
    if (-not $match.Success) {
        throw "MSBuild version is unavailable: $fileVersion"
    }
    $vsBuildVersion = $match.Value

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
    $env:NEKOSTAR_VS_BUILD_VERSION = $vsBuildVersion
    $env:CMAKE_GENERATOR = 'Visual Studio 17 2022'
    $env:CMAKE_GENERATOR_INSTANCE = "$vsRoot,version=$vsBuildVersion"
    $env:CMAKE_SYSTEM_VERSION = $windowsSdk.Name
    $env:CC = Join-Path $msvcBin 'cl.exe'
    $env:CXX = $env:CC
    $env:RC = Join-Path $windowsSdkBin 'rc.exe'
    $env:INCLUDE = @(
        (Join-Path $msvc.FullName 'include'),
        (Join-Path $windowsSdkRoot "Include\$($windowsSdk.Name)\ucrt"),
        (Join-Path $windowsSdkRoot "Include\$($windowsSdk.Name)\shared"),
        (Join-Path $windowsSdkRoot "Include\$($windowsSdk.Name)\um"),
        (Join-Path $windowsSdkRoot "Include\$($windowsSdk.Name)\winrt"),
        (Join-Path $windowsSdkRoot "Include\$($windowsSdk.Name)\cppwinrt")
    ) -join ';'
    $env:LIB = @(
        (Join-Path $msvc.FullName 'lib\x64'),
        (Join-Path $windowsSdkRoot "Lib\$($windowsSdk.Name)\ucrt\x64"),
        (Join-Path $windowsSdkRoot "Lib\$($windowsSdk.Name)\um\x64")
    ) -join ';'
    $env:PUB_CACHE = $cache.Pub
    $env:NUGET_PACKAGES = $cache.NuGet
    $env:TEMP = $cache.Temp
    $env:TMP = $cache.Temp
    $env:HOME = $cache.Home

    $preferredPath = @(
        $msvcBin,
        $windowsSdkBin,
        (Join-Path $vsRoot 'MSBuild\Current\Bin'),
        (Join-Path $vsRoot 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin'),
        (Join-Path $vsRoot 'Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja'),
        (Join-Path $sdkRoot 'flutter\bin')
    )
    $env:PATH = (@($preferredPath) + @($env:PATH -split ';') |
        Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
        Select-Object -Unique) -join ';'

    Write-Host "PortableVisualStudio: $vsRoot"
    Write-Host "PortableWindowsSdk: $windowsSdkRoot ($($windowsSdk.Name))"
    Write-Host "PortableMsvc: $($msvc.FullName)"
    Write-Host "BuildCache: $cacheRoot"
}

function Invoke-Flutter([string[]]$Arguments) {
    Assert-Leaf $flutter 'Flutter executable'
    $localAppData = Join-Path $sdkRoot 'build-cache\flutter-design\local-app-data'
    New-Item -ItemType Directory -Force -Path $localAppData | Out-Null
    $env:LOCALAPPDATA = $localAppData
    & $flutter @Arguments

    if ($LASTEXITCODE -ne 0) {
        throw "Flutter failed with exit code ${LASTEXITCODE}: $($Arguments -join ' ')"
    }
}

function Invoke-FlutterTestSuite {
    $tests = Get-ChildItem -LiteralPath (Join-Path $projectRoot 'test') -Filter '*.dart' -File | Sort-Object Name
    foreach ($test in $tests) {
        $relative = [IO.Path]::GetRelativePath($projectRoot, $test.FullName).Replace('\\', '/')
                Write-Host "TestFile: $relative"
        Invoke-Flutter @('test', '--no-pub', '--concurrency=1', $relative)
        Start-Sleep -Seconds 1
    }
}



Push-Location $projectRoot
try {
    switch ($Action) {
                        'Analyze' { Invoke-Flutter @('analyze') }
        'Test' { Invoke-FlutterTestSuite }


        'BuildAndroidRelease' { Invoke-Flutter @('build', 'apk', '--release') }
        'BuildAndroidReleaseSlim' {
            $splitDebugInfo = Join-Path $projectRoot 'verification\android-symbols'
            New-Item -ItemType Directory -Force -Path $splitDebugInfo | Out-Null
            Invoke-Flutter @(
                'build',
                'apk',
                '--release',
                '--split-per-abi',
                '--obfuscate',
                "--split-debug-info=$splitDebugInfo",
                '--tree-shake-icons'
            )
        }
        'BuildWebDebug' { Invoke-Flutter @('build', 'web', '--debug') }
                'BuildWindowsDebug' {
            Initialize-PortableWindowsToolchain
            Invoke-Flutter @('build', 'windows', '--debug')
        }
        'BuildWindowsRelease' {
            Initialize-PortableWindowsToolchain
            Invoke-Flutter @('build', 'windows', '--release')
        }

                        'BuildAllDebug' {
            Write-Host 'Android Debug packaging is prohibited; BuildAllDebug excludes Android.'
            Initialize-PortableWindowsToolchain
            Invoke-Flutter @('build', 'windows', '--debug')
        }
        'RunWindowsDebug' {
            Initialize-PortableWindowsToolchain
            Invoke-Flutter @('build', 'windows', '--debug')
            $executable = Join-Path $projectRoot 'build\windows\x64\runner\Debug\flutter_design.exe'
            Assert-Leaf $executable 'Windows debug executable'
            Start-Process -FilePath $executable -WindowStyle Normal
        }
    }
} finally {
    Pop-Location
}
