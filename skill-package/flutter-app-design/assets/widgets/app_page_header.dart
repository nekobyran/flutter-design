import 'package:flutter/material.dart';

class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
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

  /// Programmatic page rule: nested pages get a back button automatically.
  ///
  /// This also forces readable controls below the injected system/window top
  /// safe area, so only background may occupy the title/status underlay.
  final bool automaticallyImplyLeading;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final navigator = Navigator.maybeOf(context);
    final effectiveLeading =
        leading ??
        (automaticallyImplyLeading && (navigator?.canPop() ?? false)
            ? IconButton(
                key: const ValueKey('app-page-header-auto-back'),
                tooltip: '返回',
                onPressed: () => navigator?.maybePop(),
                icon: const Icon(Icons.arrow_back_rounded),
              )
            : null);
    return ColoredBox(
      // The header is part of the app's main background layer, not a separate
      // band: it paints the scaffold color so the window material stays
      // continuous from the top edge down instead of adding a tonal strip
      // under the title bar.
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 16, 18),
          child: Row(
            children: [
              if (effectiveLeading != null) ...[
                SizedBox(width: 48, height: 48, child: effectiveLeading),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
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
