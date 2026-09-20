import 'package:flutter/material.dart';
import 'package:flutter_design_ui/flutter_design_ui.dart' as ui;

import '../platform/app_file_picker_platform.dart';

export 'package:flutter_design_ui/flutter_design_ui.dart'
    show AppFileBrowserPlatform, AppFileEntry, AppFileFilter;

Future<ui.AppFileEntry?> showAppFilePickerDialog(
  BuildContext context, {
  ui.AppFileBrowserPlatform browser = const IoAppFileBrowserPlatform(),
  String? initialDirectory,
  List<ui.AppFileFilter> filters = const <ui.AppFileFilter>[],
  String title = '选择文件',
  String cancelLabel = '取消',
  String selectLabel = '选择',
}) =>
    ui.showAppFilePickerDialog(
      context,
      browser: browser,
      initialDirectory: initialDirectory,
      filters: filters,
      title: title,
      cancelLabel: cancelLabel,
      selectLabel: selectLabel,
    );

class AppFilePickerButton extends StatelessWidget {
  const AppFilePickerButton({
    super.key,
    required this.onChanged,
    this.value,
    this.browser = const IoAppFileBrowserPlatform(),
    this.initialDirectory,
    this.filters = const <ui.AppFileFilter>[],
    this.enabled = true,
    this.browseLabel = '选择文件',
    this.emptyLabel = '未选择文件',
  });

  final ui.AppFileEntry? value;
  final ValueChanged<ui.AppFileEntry?> onChanged;
  final ui.AppFileBrowserPlatform browser;
  final String? initialDirectory;
  final List<ui.AppFileFilter> filters;
  final bool enabled;
  final String browseLabel;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    return ui.AppFilePickerButton(
      value: value,
      onChanged: onChanged,
      browser: browser,
      initialDirectory: initialDirectory,
      filters: filters,
      enabled: enabled,
      browseLabel: browseLabel,
      emptyLabel: emptyLabel,
    );
  }
}
