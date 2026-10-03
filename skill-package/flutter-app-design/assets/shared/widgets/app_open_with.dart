import 'package:flutter/material.dart';

import '../platform/app_open_with_platform.dart';
import 'app_material_dialog.dart';

Future<AppOpenWithEntry?> showAppMoreWaysToOpenDialog(
  BuildContext context, {
  required List<AppOpenWithEntry> handlers,
  String title = '更多方式打开',
  String emptyLabel = '没有找到可打开此文件的应用',
  String cancelLabel = '取消',
}) {
  return showAppMaterialDialog<AppOpenWithEntry>(
    context,
    barrierDismissible: false,
    builder: (context) {
      final size = MediaQuery.sizeOf(context);
      final compact = size.width < 620 || size.height < 560;
      final content = Material(
        key: const ValueKey('app-open-with-dialog'),
        color: Theme.of(context).colorScheme.surface,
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
              Expanded(
                child: handlers.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(emptyLabel, textAlign: TextAlign.center),
                        ),
                      )
                    : GridView.builder(
                        key: const ValueKey('app-open-with-handler-grid'),
                        padding: const EdgeInsets.all(16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: .92,
                            ),
                        itemCount: handlers.length,
                        itemBuilder: (context, index) {
                          final handler = handlers[index];
                          return InkWell(
                            key: ValueKey(
                              'app-open-with-handler-${handler.id}',
                            ),
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => Navigator.of(context).pop(handler),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const CircleAvatar(
                                    radius: 24,
                                    child: Icon(Icons.open_in_new_rounded),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    handler.label,
                                    maxLines: 2,
                                    textAlign: TextAlign.center,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (handler.detail != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      handler.detail!,
                                      maxLines: 1,
                                      textAlign: TextAlign.center,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.labelSmall,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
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
        child: SizedBox(width: 640, height: 560, child: content),
      );
    },
  );
}

class AppMoreWaysToOpenButton extends StatefulWidget {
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
