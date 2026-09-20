import 'package:flutter/widgets.dart';

import 'fd_tab_session.dart';

typedef FdTabContentBuilder = Widget Function(
  BuildContext context,
  FdTabSession session,
);

@immutable
class FdWorkspaceTab {
  FdWorkspaceTab({
    required this.id,
    required this.title,
    required this.session,
    required this.builder,
    this.icon,
    this.canClose = true,
  }) {
    if (id != session.id) {
      throw ArgumentError.value(
        id,
        'id',
        'Tab id must match session.id (${session.id}).',
      );
    }
  }

  final String id;
  final String title;
  final FdTabSession session;
  final IconData? icon;
  final bool canClose;
  final FdTabContentBuilder builder;
}
