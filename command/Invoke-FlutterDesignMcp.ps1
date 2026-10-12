[CmdletBinding()]
param([string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$OutputEncoding = [Text.UTF8Encoding]::new($false)

$serverScript = Join-Path $ProjectRoot 'tool\flutter_design_mcp_server.dart'
if (-not (Test-Path -LiteralPath $serverScript -PathType Leaf)) {
    throw "FlutterDesign MCP server script not found: $serverScript"
}

$dartCandidates = [System.Collections.Generic.List[string]]::new()
$dartCommand = Get-Command dart -ErrorAction SilentlyContinue | Select-Object -First 1
if ($dartCommand) { $dartCandidates.Add($dartCommand.Source) }
foreach ($candidate in @(
    'D:\vibecoding\sdk\flutter\bin\dart.bat',
    'D:\vibecoding\sdk\flutter-3.47.5\bin\dart.bat',
    (Join-Path $ProjectRoot 'sdk\flutter\bin\dart.bat'),
    (Join-Path $ProjectRoot 'sdk\flutter-3.47.5\bin\dart.bat')
)) {
        if ((Test-Path -LiteralPath $candidate -PathType Leaf) -and -not $dartCandidates.Contains($candidate)) {
        $dartCandidates.Add($candidate)
    }
}
if ($dartCandidates.Count -eq 0) {
    throw 'Dart executable not found. Install Flutter/Dart under D:\vibecoding\sdk or add dart to PATH.'
}

& $dartCandidates[0] $serverScript '--project-root' $ProjectRoot
exit $LASTEXITCODE
