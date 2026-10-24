import 'package:flutter/material.dart';

import '../../theme/app_ui_tokens.dart';
import 'app_acrylic_material.dart';
import 'app_auto_page_back_button.dart';
import 'app_master_detail_pane_header.dart';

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

  /// Programmatic page rule: dismissible routes get a
  /// [AppAutoPageBackButton], while a root page keeps the leading area empty.
  ///
  /// This also forces readable controls below the injected system/window top
  /// safe area, so only background may occupy the title/status underlay.
  final bool automaticallyImplyLeading;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final effectiveLeading =
        leading ??
        (automaticallyImplyLeading && AppAutoPageBackButton.isAvailable(context)
            ? const AppAutoPageBackButton(
                key: ValueKey('app-page-header-auto-back'),
              )
            : null);
    if (AppUiTokens.usesDesktopLayout(context)) {
      return AppMasterDetailPaneHeader(
        title: title,
        subtitle: subtitle,
        leading: effectiveLeading,
        actions: actions,
      );
    }
    return ColoredBox(
      // The header shares the primary workspace background: a regular scaffold
      // fill outside acrylic, and no extra painted band over live material.
      color: AppAcrylicMaterial.windowFill(
        context,
        Theme.of(context).scaffoldBackgroundColor,
      ),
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
