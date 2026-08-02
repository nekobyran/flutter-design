param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('Analyze', 'Test', 'BuildAndroidDebug', 'BuildWindowsDebug', 'BuildAllDebug', 'RunWindowsDebug')]
    [string]$Action
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
Push-Location $projectRoot
try {
    switch ($Action) {
        'Analyze' { & flutter analyze }
        'Test' { & flutter test }
        'BuildAndroidDebug' { & flutter build apk --debug }
        'BuildWindowsDebug' { & flutter build windows --debug }
        'BuildAllDebug' {
            & flutter build apk --debug
            if ($LASTEXITCODE -eq 0) { & flutter build windows --debug }
        }
        'RunWindowsDebug' {
            & flutter build windows --debug
            if ($LASTEXITCODE -eq 0) {
                Start-Process -FilePath (Join-Path $projectRoot 'build\windows\x64\runner\Debug\flutter_design.exe') -WindowStyle Normal
            }
        }
    }
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally {
    Pop-Location
}
