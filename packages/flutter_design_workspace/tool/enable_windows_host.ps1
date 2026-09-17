param(
  [Parameter(Mandatory = $false)]
  [string]$ProjectRoot = (Get-Location).Path
)

$ErrorActionPreference = 'Stop'
$main = Join-Path $ProjectRoot 'windows\runner\main.cpp'
if (-not (Test-Path $main)) {
  throw "Windows runner not found: $main"
}

$content = [IO.File]::ReadAllText($main)
if ($content.Contains('window.SetQuitOnClose(false);')) {
  Write-Host 'FlutterDesign workspace Windows host is already enabled.'
  exit 0
}

$needle = 'window.SetQuitOnClose(true);'
if (-not $content.Contains($needle)) {
  throw 'Expected Flutter Windows SetQuitOnClose(true) host contract was not found. Refusing an unsafe fuzzy edit.'
}

$updated = $content.Replace($needle, 'window.SetQuitOnClose(false);')
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[IO.File]::WriteAllText($main, $updated, $utf8NoBom)
Write-Host "Enabled FlutterDesign multi-window host contract: $main"
