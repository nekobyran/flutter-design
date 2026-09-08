# v1116 worktree preservation

Source: D:\vibecoding\sdk\build-cache\flutter-design\v1116-worktree
Purpose: preserve dirty non-cache state before duplicate-worktree cleanup without overwriting current main.
Excluded: .flutter_tool_state; files already byte-identical to current main; dart_test.yaml because its only difference is line endings and Git-normalized text is identical.

Preserved files:
- analysis_options.yaml
- artifacts/kotlin-app-design/SKILL.md
- artifacts/kotlin-app-design/assets/widgets/AppCustomPaintedSignal.kt
- artifacts/kotlin-app-design/assets/widgets/AppSidebarLayout.kt
- lib/src/pages/components/components_page.dart
- lib/src/pages/components/interaction_showcase.dart
- lib/src/pages/components/navigation_showcase.dart
- lib/src/pages/components/specification_showcase.dart
- lib/src/shared/widgets/showcase_section.dart
- test/design_showcase_test.dart
