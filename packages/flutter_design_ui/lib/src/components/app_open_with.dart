import 'package:flutter/material.dart';

import '../theme/fd_surface_theme.dart';

class AppOpenWithEntry {
  const AppOpenWithEntry({required this.id, required this.label, this.detail});

  final String id;
  final String label;
  final String? detail;
}

abstract interface class AppOpenWithPlatform {
  Future<List<AppOpenWithEntry>> queryHandlers(String path);

  Future<void> openWith(String path, AppOpenWithEntry handler);
}

final class AppOpenWithPlatformException implements Exception {
  const AppOpenWithPlatformException({
    required this.code,
    required this.message,
  });

  final String code;
  final String message;

  @override
  String toString() => 'AppOpenWithPlatformException($code): $message';
}

Future<AppOpenWithEntry?> showAppMoreWaysToOpenDialog(
  BuildContext context, {
  required List<AppOpenWithEntry> handlers,
  String title = '更多方式打开',
  String emptyLabel = '没有找到可打开此文件的应用',
  String cancelLabel = '取消',
}) {
  return showDialog<AppOpenWithEntry>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final size = MediaQuery.sizeOf(context);
      final compact = size.width < 620 || size.height < 560;
      final content = Material(
        key: const ValueKey('app-open-with-dialog'),
        color: FdSurfaceTheme.of(context).surface,
        child: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 64,
                child: Padding(
                  padding: const EdgeInsets.only(left: 20, right: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.apps_rounded),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: cancelLabel,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: handlers.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(emptyLabel, textAlign: TextAlign.center),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: handlers.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final handler = handlers[index];
                          return ListTile(
                            key: ValueKey(
                              'app-open-with-handler-${handler.id}',
                            ),
                            minTileHeight: 68,
                            leading: const CircleAvatar(
                              child: Icon(Icons.open_in_new_rounded),
                            ),
                            title: Text(handler.label),
                            subtitle: handler.detail == null
                                ? null
                                : Text(handler.detail!),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => Navigator.of(context).pop(handler),
                          );
                        },
                      ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(cancelLabel),
                  ),
                ),
              ),
            ],
          ),
        ),
      );

      if (compact) return Dialog.fullscreen(child: content);
      return Dialog(
        insetPadding: const EdgeInsets.all(24),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(width: 560, height: 560, child: content),
      );
    },
  );
}

class AppMoreWaysToOpenButton extends StatefulWidget {
  const AppMoreWaysToOpenButton({
    super.key,
    required this.path,
    required this.platform,
    this.onOpened,
    this.label = '更多方式打开',
    this.emptyLabel = '没有找到可打开此文件的应用',
    this.cancelLabel = '取消',
    this.enabled = true,
  });

  final String path;
  final AppOpenWithPlatform platform;
  final ValueChanged<AppOpenWithEntry>? onOpened;
  final String label;
  final String emptyLabel;
  final String cancelLabel;
  final bool enabled;

  @override
  State<AppMoreWaysToOpenButton> createState() =>
      _AppMoreWaysToOpenButtonState();
}

class _AppMoreWaysToOpenButtonState extends State<AppMoreWaysToOpenButton> {
  bool _opening = false;

  Future<void> _showAndOpen() async {
    if (_opening || !widget.enabled) return;
    setState(() => _opening = true);
    try {
      final handlers = await widget.platform.queryHandlers(widget.path);
      if (!mounted) return;
      final selected = await showAppMoreWaysToOpenDialog(
        context,
        handlers: handlers,
        title: widget.label,
        emptyLabel: widget.emptyLabel,
        cancelLabel: widget.cancelLabel,
      );
      if (selected == null) return;
      await widget.platform.openWith(widget.path, selected);
      if (!mounted) return;
      widget.onOpened?.call(selected);
    } on AppOpenWithPlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      key: const ValueKey('app-more-ways-open-button'),
      onPressed: widget.enabled && !_opening ? _showAndOpen : null,
      icon: _opening
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.apps_rounded),
      label: Text(widget.label),
    );
  }
}
