[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$root = Split-Path -Parent $PSScriptRoot
$skill = Join-Path $root 'SKILL.md'

$required = @(
    'SKILL.md',
    'references/initialization.md',
    'references/architecture-state.md',
    'references/compose-material3.md',
    'references/navigation-lists.md',
    'references/data-background.md',
    'references/motion-performance.md',
    'references/release-build.md',
    'references/SKILL.zh-CN.md',
    'assets/widgets/README.md',
    'assets/widgets/AdaptiveSplitHandle.kt',
    'assets/widgets/WindowPreviewView.kt',
        'assets/widgets/DefaultAppIconDrawable.kt',
    'assets/widgets/DesktopWallpaperDrawable.kt',
    'assets/widgets/AppFilePicker.kt',
    'assets/widgets/AppOpenWithPicker.kt',
    'assets/widgets/AppVideoPlayer.kt',
    'assets/widgets/AppImageViewerEditor.kt',
        'assets/widgets/AppTextEditor.kt',
    'assets/widgets/AppMusicPlayer.kt',
    'assets/widgets/FlutterDesignMotion.kt',
    'assets/widgets/AppIndependentPageSwitcher.kt',
        'assets/widgets/AppDesignControls.kt',
    'assets/widgets/AppSeamlessCard.kt',
        'assets/widgets/AppToast.kt',
        'assets/widgets/AppDynamicIslandMessage.kt',
    'assets/widgets/AppLiquidGlassBottomBar.kt',
    'assets/widgets/AppWavyProgressIndicator.kt',
    'assets/widgets/AppAnchoredDropdown.kt',
    'assets/widgets/AppResponsiveCardGrid.kt',
    'scripts/verify_skill.ps1'

)

$missing = @($required | Where-Object { -not (Test-Path -LiteralPath (Join-Path $root $_) -PathType Leaf) })
if ($missing.Count -gt 0) {
    throw "Missing required files: $($missing -join ', ')"
}

$rootText = Get-Content -LiteralPath $skill -Raw -Encoding utf8
if ($rootText -notmatch '(?m)^name:\s*kotlin-app-design\s*$') {
    throw 'Frontmatter name must be kotlin-app-design.'
}
if ($rootText -notmatch '(?ms)^description:\s*>-\s*\r?\n\s+Use when\b') {
    throw 'Frontmatter description must use trigger-style Use when semantics.'
}
if ($rootText -match '[\u3400-\u4DBF\u4E00-\u9FFF]') {
    throw 'Canonical SKILL.md must not contain CJK characters.'
}

$sections = @(
    '## Trigger Conditions',
    '## Commands',
    '## Rule Properties',
    '## Rules',
    '## Workflow',
    '## Validation'
)
$lastIndex = -1
foreach ($section in $sections) {
    $index = $rootText.IndexOf($section, [StringComparison]::Ordinal)
    if ($index -lt 0) { throw "Missing required section: $section" }
    if ($index -le $lastIndex) { throw "Section order is invalid at: $section" }
    $lastIndex = $index
}

$requiredRoutes = @(
    'references/initialization.md',
    'references/architecture-state.md',
    'references/compose-material3.md',
    'references/navigation-lists.md',
    'references/data-background.md',
    'references/motion-performance.md',
    'references/release-build.md'
)
foreach ($route in $requiredRoutes) {
    if (-not $rootText.Contains($route, [StringComparison]::Ordinal)) {
        throw "Root router does not reference: $route"
    }
}

foreach ($marker in @('.kotlin-app-design-init.json', 'kotlin-app-design@init-1', 'schema=1', 'state=complete')) {
    if (-not $rootText.Contains($marker, [StringComparison]::Ordinal)) {
        throw "Missing initialization/receipt marker in root: $marker"
    }
}

$englishReferences = @(
    'references/initialization.md',
    'references/architecture-state.md',
    'references/compose-material3.md',
    'references/navigation-lists.md',
    'references/data-background.md',
    'references/motion-performance.md',
    'references/release-build.md'
)
foreach ($relative in $englishReferences) {
    $text = Get-Content -LiteralPath (Join-Path $root $relative) -Raw -Encoding utf8
    if ([string]::IsNullOrWhiteSpace($text)) { throw "Reference is empty: $relative" }
    if ($text -match '[\u3400-\u4DBF\u4E00-\u9FFF]') { throw "Canonical English reference contains CJK: $relative" }
}

$initText = Get-Content -LiteralPath (Join-Path $root 'references/initialization.md') -Raw -Encoding utf8
foreach ($marker in @('namespace', 'applicationId', 'Compose', 'Material 3', 'edge-to-edge', 'release signing', 'kotlin-app-design@init-1')) {
    if ($initText.IndexOf($marker, [StringComparison]::OrdinalIgnoreCase) -lt 0) {
        throw "Initialization is missing required ownership marker: $marker"
    }
}

$widgetRoot = Join-Path $root 'assets/widgets'
$widgetSources = @(Get-ChildItem -LiteralPath $widgetRoot -Filter '*.kt' -File)
if ($widgetSources.Count -ne 23) {
    throw "Expected exactly twenty-three reusable Kotlin source assets, found $($widgetSources.Count)."
}

foreach ($file in $widgetSources) {
    $text = Get-Content -LiteralPath $file.FullName -Raw -Encoding utf8
    if ($text -notmatch '(?m)^package\s+com\.example\.kotlindesign\.widgets\s*$') {
        throw "Reusable widget must retain the documented example package: $($file.Name)"
    }
}

$bannedNames = @('local.properties', 'google-services.json')
$bannedExtensions = @('.jks', '.keystore', '.p12', '.pfx')
foreach ($file in Get-ChildItem -LiteralPath $root -Recurse -File) {
    if ($bannedNames -contains $file.Name) { throw "Sensitive/machine-specific file must not be packaged: $($file.FullName)" }
    if ($bannedExtensions -contains $file.Extension.ToLowerInvariant()) { throw "Key material must not be packaged: $($file.FullName)" }
}

$result = [ordered]@{
    ok = $true
    root = $root
    requiredFiles = $required.Count
    widgetSources = $widgetSources.Count
    skillMarker = 'kotlin-app-design@init-1'
    canonicalLanguage = 'en'
    readingAid = 'references/SKILL.zh-CN.md'
}
$result | ConvertTo-Json -Depth 3
