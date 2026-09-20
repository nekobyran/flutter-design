import 'package:flutter/widgets.dart';

/// Provider-neutral identity for the FlutterDesign desktop view containing a
/// widget subtree.
class FdWorkspaceViewScope extends InheritedWidget {
  const FdWorkspaceViewScope({
    super.key,
    required this.viewId,
    required super.child,
  });

  final int viewId;

  static int? maybeViewIdOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FdWorkspaceViewScope>()?.viewId;

  static int viewIdOf(BuildContext context) {
    final value = maybeViewIdOf(context);
    if (value == null) {
      throw StateError('No FdWorkspaceViewScope found in context.');
    }
    return value;
  }

  @override
  bool updateShouldNotify(FdWorkspaceViewScope oldWidget) =>
      viewId != oldWidget.viewId;
}
