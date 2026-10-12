#requires -Version 7.0
<#
.SYNOPSIS
    Resolves the FlutterDesign source root that the local entry scripts should run in.
.DESCRIPTION
    The config command/flutter-design-active-source.json belongs to the project
    root that owns the running command/ directory. The delivery checkout nests one
    level deeper (<project>\verification\<name>), so that nesting is the only extra
    place consulted.

    Registered sources are the ones listed in the config. A requested root is
    redirected only when it is itself registered, so consumer projects, .tmp
    template copies and any other explicit root keep their own path.

    A config that exists is validated strictly: activeSource, its sources entry,
    and the active directory must all be present. A missing config means "not
    configured" and the requested root is returned unchanged.
#>
function Resolve-FlutterDesignActiveSourceRoot {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ModuleRoot,
        [Parameter(Mandatory)][string]$ProjectRoot
    )

    $configPath = $null
    $ownerRoots = [System.Collections.Generic.List[string]]::new()
    $ownerRoots.Add($ModuleRoot)
    if ((Split-Path -Leaf (Split-Path -Parent $ModuleRoot)) -ieq 'verification') {
        $ownerRoots.Add((Split-Path -Parent (Split-Path -Parent $ModuleRoot)))
    }
    foreach ($ownerRoot in $ownerRoots) {
        $candidate = Join-Path $ownerRoot 'command\flutter-design-active-source.json'
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { $configPath = $candidate; break }
    }
    if ($null -eq $configPath) { return $ProjectRoot }

    $config = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json -Depth 4
    $activeProperty = $config.PSObject.Properties['activeSource']
    if ($null -eq $activeProperty -or [string]::IsNullOrWhiteSpace([string]$activeProperty.Value)) {
        throw "Active source config '$configPath' is invalid: activeSource must be a non-empty string."
    }
    $activeName = [string]$activeProperty.Value
    $sourcesProperty = $config.PSObject.Properties['sources']
    if ($null -eq $sourcesProperty -or $null -eq $sourcesProperty.Value) {
        throw "Active source config '$configPath' is invalid: sources must map source names to project roots for activeSource '$activeName'."
    }

    $ownerRoot = Split-Path -Parent (Split-Path -Parent $configPath)
    $registered = @{}
    $activeRoot = $null
    foreach ($property in @($sourcesProperty.Value.PSObject.Properties)) {
        if ([string]::IsNullOrWhiteSpace([string]$property.Value)) {
            throw "Active source config '$configPath' is invalid: sources.$($property.Name) must be a non-empty path."
        }
        $value = ([string]$property.Value).Replace('/', '\')
        if (-not [System.IO.Path]::IsPathRooted($value)) { $value = Join-Path $ownerRoot $value }
        $full = [System.IO.Path]::GetFullPath($value)
        $registered[$full] = $property.Name
        if ($property.Name -eq $activeName) { $activeRoot = $full }
    }
    if ($null -eq $activeRoot) {
        throw "Active source config '$configPath' is invalid: sources has no '$activeName' entry (registered: $(@($registered.Values | Sort-Object) -join ', '))."
    }
    if (-not (Test-Path -LiteralPath $activeRoot -PathType Container)) {
        throw "Active source config '$configPath' is invalid: active source '$activeName' points at a missing directory: $activeRoot"
    }

    $requested = [System.IO.Path]::GetFullPath($ProjectRoot)
    foreach ($full in $registered.Keys) {
        if ([string]::Equals($full, $requested, [System.StringComparison]::OrdinalIgnoreCase)) { return $activeRoot }
    }
    return $ProjectRoot
}