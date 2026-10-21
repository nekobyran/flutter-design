#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$ExecutablePath,
    [string]$ShortcutPath = 'C:\Users\Administrator\Desktop\project\FlutterDesign.lnk'
)
$ErrorActionPreference = 'Stop'

$executable = (Resolve-Path -LiteralPath $ExecutablePath).Path
$shortcutDirectory = Split-Path -Parent $ShortcutPath
New-Item -ItemType Directory -Force -Path $shortcutDirectory | Out-Null

$workingDirectory = Split-Path -Parent $executable
$iconLocation = "$executable,0"
$shell = New-Object -ComObject WScript.Shell
$link = $shell.CreateShortcut($ShortcutPath)
$link.TargetPath = $executable
$link.WorkingDirectory = $workingDirectory
$link.IconLocation = $iconLocation
$link.Arguments = ''
$link.WindowStyle = 1
$link.Description = 'FlutterDesign latest verified Windows build'
$link.Save()

$saved = $shell.CreateShortcut($ShortcutPath)
[pscustomobject][ordered]@{
    shortcutPath = (Get-Item -LiteralPath $ShortcutPath).FullName
    targetPath = $saved.TargetPath
    workingDirectory = $saved.WorkingDirectory
    iconLocation = $saved.IconLocation
    productVersion = (Get-Item -LiteralPath $executable).VersionInfo.ProductVersion
} | ConvertTo-Json -Compress
