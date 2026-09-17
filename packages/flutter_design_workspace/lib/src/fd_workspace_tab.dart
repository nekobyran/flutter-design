import 'package:flutter/widgets.dart';

import 'fd_tab_session.dart';

typedef FdTabContentBuilder = Widget Function(
  BuildContext context,
  FdTabSession session,
);

@immutable
class FdWorkspaceTab {
  const FdWorkspaceTab({
    required this.id,
    required this.title,
    required this.session,
    required this.builder,
    this.icon,
    this.canClose = true,
  }) : assert(id == session.id, 'Tab and session ids must match.');

  final String id;
  final String title;
  final FdTabSession session;
  final IconData? icon;
  final bool canClose;
  final FdTabContentBuilder builder;
}
