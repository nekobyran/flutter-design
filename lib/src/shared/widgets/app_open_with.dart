import 'package:flutter/material.dart';
import 'package:flutter_design_ui/flutter_design_ui.dart' as ui;

import '../platform/app_open_with_platform.dart';

export 'package:flutter_design_ui/flutter_design_ui.dart'
    show AppOpenWithEntry, AppOpenWithPlatform, AppOpenWithPlatformException;

Future<ui.AppOpenWithEntry?> showAppMoreWaysToOpenDialog(
  BuildContext context, {
  required List<ui.AppOpenWithEntry> handlers,
  String title = '更多方式打开',
  String emptyLabel = '没有找到可打开此文件的应用',
  String cancelLabel = '取消',
}) =>
    ui.showAppMoreWaysToOpenDialog(
      context,
      handlers: handlers,
      title: title,
      emptyLabel: emptyLabel,
      cancelLabel: cancelLabel,
    );

class AppMoreWaysToOpenButton extends StatelessWidget {
  const AppMoreWaysToOpenButton({
    super.key,
    required this.path,
    this.platform = const MethodChannelAppOpenWithPlatform(),
    this.onOpened,
    this.label = '更多方式打开',
    this.emptyLabel = '没有找到可打开此文件的应用',
    this.cancelLabel = '取消',
    this.enabled = true,
  });

  final String path;
  final ui.AppOpenWithPlatform platform;
  final ValueChanged<ui.AppOpenWithEntry>? onOpened;
  final String label;
  final String emptyLabel;
  final String cancelLabel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return ui.AppMoreWaysToOpenButton(
      path: path,
      platform: platform,
      onOpened: onOpened,
      label: label,
      emptyLabel: emptyLabel,
      cancelLabel: cancelLabel,
      enabled: enabled,
    );
  }
}
