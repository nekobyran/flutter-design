import 'package:flutter/widgets.dart';

typedef FdTabContentBuilder = Widget Function(BuildContext context);

@immutable
class FdWorkspaceTab {
  const FdWorkspaceTab({
    required this.id,
    required this.title,
    required this.builder,
    this.icon,
    this.canClose = true,
  });

  final String id;
  final String title;
  final IconData? icon;
  final bool canClose;
  final FdTabContentBuilder builder;
}
