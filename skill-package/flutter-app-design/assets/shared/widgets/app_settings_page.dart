import 'package:flutter/material.dart';

import '../../theme/app_ui_tokens.dart';
import 'app_category_bar.dart';
import 'app_content_page_switcher.dart';
import 'app_material_dialog.dart';
import 'app_page_header.dart';

const appSettingsPageActionBreakpoint = 720.0;

class AppSettingsSection {
  const AppSettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;
}

class AppSettingsCategory {
  const AppSettingsCategory({required this.label, required this.sections});

  final String label;
  final List<AppSettingsSection> sections;
}

/// Category-tab settings page with fixed save/restore actions.
///
/// Detail pages are intentionally divider-free: hierarchy comes from
/// highlighted section titles, surfaces, and spacing.
class AppSettingsPage extends StatefulWidget {
  const AppSettingsPage({
    super.key,
    required this.categories,
    required this.onSave,
    required this.onRestoreDefaults,
    this.title = '设置',
    this.subtitle,
    this.initialCategoryIndex = 0,
    this.onCategorySelected,
    this.saveEnabled = true,
    this.restoreDefaultsEnabled = true,
  }) : assert(categories.length > 0),
       assert(
         initialCategoryIndex >= 0 && initialCategoryIndex < categories.length,
       );

  final List<AppSettingsCategory> categories;
  final VoidCallback onSave;
  final VoidCallback onRestoreDefaults;
  final String title;
  final String? subtitle;
  final int initialCategoryIndex;
  final ValueChanged<int>? onCategorySelected;
  final bool saveEnabled;
  final bool restoreDefaultsEnabled;

  @override
  State<AppSettingsPage> createState() => _AppSettingsPageState();
}

class _AppSettingsPageState extends State<AppSettingsPage> {
  late int _selectedCategoryIndex;

  @override
  void initState() {
    super.initState();
    _selectedCategoryIndex = widget.initialCategoryIndex;
  }

  void _selectCategory(int index) {
    setState(() => _selectedCategoryIndex = index);
    widget.onCategorySelected?.call(index);
  }

  Future<void> _requestRestoreDefaults() async {
    final confirmed = await showAppMaterialDialog<bool>(
      context,
      builder: (dialogContext) => AlertDialog(
        key: const ValueKey('app-settings-restore-dialog'),
        title: const Text('恢复默认设置？'),
        content: const Text('此操作会重置全部设置，且不会自动保存。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              '恢复默认',
              style: TextStyle(
                color: Theme.of(dialogContext).colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      widget.onRestoreDefaults();
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedCategory = _selectedCategoryIndex.clamp(
      0,
      widget.categories.length - 1,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final labeledActions =
            constraints.maxWidth >= appSettingsPageActionBreakpoint;
        return Column(
          children: [
            AppPageHeader(title: widget.title, subtitle: widget.subtitle),
            AppCategoryBar(
              labels: [
                for (final category in widget.categories) category.label,
              ],
              selectedIndex: selectedCategory,
              onSelected: _selectCategory,
              actions: [
                if (labeledActions) ...[
                  FilledButton.tonalIcon(
                    key: const ValueKey('app-settings-save'),
                    onPressed: widget.saveEnabled ? widget.onSave : null,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: const Text('保存'),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    key: const ValueKey('app-settings-restore-defaults'),
                    onPressed: widget.restoreDefaultsEnabled
                        ? _requestRestoreDefaults
                        : null,
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: const Text('恢复默认'),
                  ),
                ] else ...[
                  IconButton(
                    key: const ValueKey('app-settings-save'),
                    onPressed: widget.saveEnabled ? widget.onSave : null,
                    tooltip: '保存',
                    icon: const Icon(Icons.save_outlined),
                  ),
                  IconButton(
                    key: const ValueKey('app-settings-restore-defaults'),
                    onPressed: widget.restoreDefaultsEnabled
                        ? _requestRestoreDefaults
                        : null,
                    tooltip: '恢复默认',
                    icon: const Icon(Icons.restart_alt_rounded),
                  ),
                ],
              ],
            ),
            Expanded(
              child: AppContentPageSwitcher(
                child: KeyedSubtree(
                  key: ValueKey(
                    'app-settings-category-content-$selectedCategory',
                  ),
                  child: _AppSettingsCategoryView(
                    category: widget.categories[selectedCategory],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AppSettingsCategoryView extends StatelessWidget {
  const _AppSettingsCategoryView({required this.category});

  final AppSettingsCategory category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final desktop = AppUiTokens.usesDesktopLayout(context);
    return ListView(
      key: PageStorageKey('app-settings-category-${category.label}'),
      padding: desktop
          ? AppUiTokens.desktopSettingsPadding
          : const EdgeInsets.fromLTRB(32, 28, 32, 48),
      children: [
        for (final section in category.sections)
          Padding(
            padding: EdgeInsets.only(
              bottom: desktop ? AppUiTokens.desktopSettingsSectionGap : 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Text(
                    section.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: desktop ? FontWeight.w600 : FontWeight.w700,
                    ),
                  ),
                ),
                ...section.children,
              ],
            ),
          ),
      ],
    );
  }
}
