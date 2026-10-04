#requires -Version 7.0
[CmdletBinding()]
param(
    [ValidateSet('All', 'Toolkit', 'Devtools')]
    [string]$Target = 'All',
    [string]$SdkRoot = 'D:\vibecoding\sdk\flutterdesign-mcp'
)
$ErrorActionPreference = 'Stop'

function Resolve-Dart {
    $command = Get-Command dart -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
    foreach ($candidate in @(
        'D:\vibecoding\sdk\flutter\bin\dart.bat',
        'D:\vibecoding\sdk\flutter-3.47.5\bin\dart.bat'
    )) {
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
    }
    throw 'Dart executable not found under D:\vibecoding\sdk and is not on PATH.'
}

function Resolve-Flutter {
    $command = Get-Command flutter -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
    foreach ($candidate in @(
        'D:\vibecoding\sdk\flutter\bin\flutter.bat',
        'D:\vibecoding\sdk\flutter-3.47.5\bin\flutter.bat'
    )) {
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
    }
    throw 'Flutter executable not found under D:\vibecoding\sdk and is not on PATH.'
}

function Sync-Repository {
    param([string]$Name, [string]$Repository)
    $sourceRoot = Join-Path $SdkRoot 'src'
    New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null
    $destination = Join-Path $sourceRoot $Name

    if (-not (Test-Path -LiteralPath (Join-Path $destination '.git') -PathType Container)) {
        git clone --depth 1 $Repository $destination
        if ($LASTEXITCODE -ne 0) { throw "git clone failed for $Repository" }
        return $destination
    }

    Push-Location $destination
    try {
        $dirty = git status --porcelain
        if ($dirty) {
            throw "Refusing to update modified upstream checkout: $destination"
        }
        git pull --ff-only
        if ($LASTEXITCODE -ne 0) { throw "git pull failed for $Repository" }
    } finally {
        Pop-Location
    }
    return $destination
}

$dart = Resolve-Dart
$binRoot = Join-Path $SdkRoot 'bin'
New-Item -ItemType Directory -Path $binRoot -Force | Out-Null

if ($Target -in @('All', 'Toolkit')) {
    $source = Sync-Repository -Name 'mcp_flutter' -Repository 'https://github.com/Arenukvern/mcp_flutter.git'
        $serverRoot = Join-Path $source 'mcp_server_dart'
    Push-Location $serverRoot
    try {
                & (Resolve-Flutter) pub get
        if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed for mcp_flutter.' }
        Push-Location $source
        try {
            & (Resolve-Dart) run 'mcp_server_dart/tool/build_skill_assets.dart'
            if ($LASTEXITCODE -ne 0) { throw 'skill asset sync failed for mcp_flutter.' }
        } finally {
            Pop-Location
        }
        & (Resolve-Dart) compile exe 'bin/flutter_mcp_toolkit_server.dart' -o (Join-Path $binRoot 'flutter-mcp-toolkit-server.exe')
        if ($LASTEXITCODE -ne 0) { throw 'dart compile failed for mcp_flutter.' }
    } finally {
        Pop-Location
    }
}

if ($Target -in @('All', 'Devtools')) {
    $source = Sync-Repository -Name 'flutter-devtools-mcp' -Repository 'https://github.com/devstroop/flutter-devtools-mcp.git'
    Push-Location $source
    try {
        & $dart pub get
        if ($LASTEXITCODE -ne 0) { throw 'dart pub get failed for flutter-devtools-mcp.' }
        & $dart compile exe 'bin/server.dart' -o (Join-Path $binRoot 'fdtools_server.exe')
        if ($LASTEXITCODE -ne 0) { throw 'dart compile failed for flutter-devtools-mcp.' }
    } finally {
        Pop-Location
    }
}

Write-Output "FlutterDesign MCP upstreams installed under $SdkRoot"
