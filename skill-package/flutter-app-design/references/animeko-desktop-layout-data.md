# Animeko desktop layout data

Use this reference when implementing desktop default window size or landscape list-detail widths.

Pinned upstream state:

- Animeko commit: `7d74425b703938e9a50860216a9bd272f881fd95`.
- `app/desktop/src/main/kotlin/AniDesktop.kt` sets `defaultSize = DpSize(1301.dp, 855.dp)`, clamps each axis to the screen size, and centers the initial window.
- `app/shared/ui-adaptive/src/commonMain/kotlin/ui/adaptive/AniListDetailPaneScaffold.kt` returns a 360dp list pane from the 840dp expanded breakpoint and a 412dp list pane from the 1200dp large breakpoint.
- Animeko settings uses `AniListDetailPaneScaffold` without overriding `listPanePreferredWidth`, so the settings list inherits those adaptive values.

Flutter mapping:

- Windows default size tokens and native runner: 1301×855 logical pixels, centered and clamped to the available work area.
- `AppAdaptiveMasterDetailLayout`: 360dp master width below 1200dp; 412dp at or above 1200dp. The two-pane caller owns the 840dp breakpoint and switches to single-pane below it.
- Preserve the optional explicit `masterWidth` only for a real product-specific layout requirement.

Source URLs:

- `https://github.com/open-ani/animeko/blob/7d74425b703938e9a50860216a9bd272f881fd95/app/desktop/src/main/kotlin/AniDesktop.kt`
- `https://github.com/open-ani/animeko/blob/7d74425b703938e9a50860216a9bd272f881fd95/app/shared/ui-adaptive/src/commonMain/kotlin/ui/adaptive/AniListDetailPaneScaffold.kt`
- `https://github.com/open-ani/animeko/blob/7d74425b703938e9a50860216a9bd272f881fd95/app/shared/ui-settings/src/commonMain/kotlin/ui/settings/SettingsScreen.kt`
