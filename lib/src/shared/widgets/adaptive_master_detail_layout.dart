import 'package:flutter/material.dart';

class AppAdaptiveMasterDetailLayout extends StatelessWidget {
  const AppAdaptiveMasterDetailLayout({
    super.key,
    required this.master,
    required this.detail,
    this.masterKey,
    this.detailKey,
    this.masterWidth = 320,
    this.gap = 16,
    this.detailRadius = 28,
  });

  final Widget master;
  final Widget detail;
  final Key? masterKey;
  final Key? detailKey;
  final double masterWidth;
  final double gap;
  final double detailRadius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            key: masterKey,
            color: colors.surface,
            child: SizedBox(width: masterWidth, child: master),
          ),
          SizedBox(width: gap),
          Expanded(
            key: detailKey,
            child: Material(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(detailRadius),
              clipBehavior: Clip.antiAlias,
              child: detail,
            ),
          ),
        ],
      ),
    );
  }
}
