import 'package:flutter/material.dart';

/// Shared pane header geometry for both master-detail page families.
///
/// Put this inside each pane's SafeArea so both pane surfaces can still extend
/// behind the status bar while the readable title baseline stays identical.
class AppMasterDetailPaneHeader extends StatelessWidget {
  const AppMasterDetailPaneHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
    this.automaticallyImplyLeading = true,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final bool automaticallyImplyLeading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final navigator = Navigator.maybeOf(context);
    final effectiveLeading =
        leading ??
        (automaticallyImplyLeading && (navigator?.canPop() ?? false)
            ? IconButton(
                key: const ValueKey('app-pane-header-auto-back'),
                tooltip: '返回',
                onPressed: () => navigator?.maybePop(),
                icon: const Icon(Icons.arrow_back_rounded),
              )
            : null);
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: subtitle == null ? 72 : 84,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          child: Row(
            children: [
              if (effectiveLeading != null) ...[
                SizedBox(width: 48, height: 48, child: effectiveLeading),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}
