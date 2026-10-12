import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../platform/app_open_with_platform.dart';
import 'app_material_dialog.dart';
import 'app_responsive_grid.dart';
import 'app_toast.dart';

Future<AppOpenWithEntry?> showAppMoreWaysToOpenDialog(
  BuildContext context, {
  required List<AppOpenWithEntry> handlers,
  required String filePath,
  String title = '更多方式打开',
  String emptyLabel = '没有找到可打开此文件的应用',
  String cancelLabel = '取消',
}) {
  return showAppMaterialDialog<AppOpenWithEntry>(
    context,
    barrierDismissible: false,
    desktopMaxWidth: 1180,
    builder: (context) {
      final size = MediaQuery.sizeOf(context);
      final desktop = appMaterialDialogUsesDesktopPresentation(context);
      final compact = size.width < 620 || size.height < 560;
      final denseDesktopGrid = desktop && !compact;
      final fileName = _fileNameFromPath(filePath);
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
                          key: const ValueKey('app-open-with-title'),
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
              Padding(
                key: const ValueKey('app-open-with-file'),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.description_outlined,
                      size: 20,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            filePath,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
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
                    : AppResponsiveGrid(
                        key: const ValueKey('app-open-with-handler-grid'),
                        padding: const EdgeInsets.all(16),
                        itemCount: handlers.length,
                        minItemWidth: denseDesktopGrid ? 96 : 112,
                        maxItemWidth: denseDesktopGrid ? 128 : 148,
                        minColumns: 2,
                        maxColumns: denseDesktopGrid ? 10 : 6,
                        crossAxisSpacing: denseDesktopGrid ? 8 : 10,
                        mainAxisSpacing: denseDesktopGrid ? 8 : 10,
                        itemExtent: denseDesktopGrid ? 128 : 132,
                        itemBuilder: (context, index) {
                          final handler = handlers[index];
                          return Material(
                            key: ValueKey(
                              'app-open-with-handler-${handler.id}',
                            ),
                            color: Theme.of(
                              context,
                            ).colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(14),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => Navigator.of(context).pop(handler),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 10,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _AppOpenWithIconView(icon: handler.icon),
                                    const SizedBox(height: 7),
                                    // 5:2 follows the two text styles' line
                                    // metrics so a two-line label and a
                                    // one-line detail fit the card at the
                                    // normal text scale, and shrink instead of
                                    // overflowing when text is scaled up.
                                    Flexible(
                                      flex: 5,
                                      child: Text(
                                        handler.label,
                                        maxLines: 2,
                                        textAlign: TextAlign.center,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                    if (handler.detail != null) ...[
                                      const SizedBox(height: 3),
                                      Flexible(
                                        flex: 2,
                                        child: Text(
                                          handler.detail!,
                                          maxLines: 1,
                                          textAlign: TextAlign.center,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.labelSmall,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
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

      if (desktop) {
        return SizedBox(
          width: math.min(1180, size.width),
          height: math.min(640, size.height),
          child: content,
        );
      }
      if (compact) return Dialog.fullscreen(child: content);
      return Dialog(
        insetPadding: const EdgeInsets.all(24),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(width: 640, height: 560, child: content),
      );
    },
  );
}

String _fileNameFromPath(String path) {
  final normalized = path.replaceAll('\\', '/');
  final trimmed = normalized.endsWith('/') && normalized.length > 1
      ? normalized.substring(0, normalized.length - 1)
      : normalized;
  final index = trimmed.lastIndexOf('/');
  return index >= 0 ? trimmed.substring(index + 1) : trimmed;
}

class _AppOpenWithIconView extends StatefulWidget {
  const _AppOpenWithIconView({required this.icon});

  final AppOpenWithIcon? icon;

  @override
  State<_AppOpenWithIconView> createState() => _AppOpenWithIconViewState();
}

class _AppOpenWithIconViewState extends State<_AppOpenWithIconView> {
  static const double _iconSize = 36;

  ui.Image? _image;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void didUpdateWidget(covariant _AppOpenWithIconView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.icon, widget.icon)) {
      _decode();
    }
  }

  @override
  void dispose() {
    _generation++;
    _image?.dispose();
    super.dispose();
  }

  void _decode() {
    final icon = widget.icon;
    final generation = ++_generation;
    _image?.dispose();
    _image = null;
    if (icon == null) return;
    ui.decodeImageFromPixels(
      icon.rgba,
      icon.width,
      icon.height,
      ui.PixelFormat.rgba8888,
      (image) {
        if (!mounted || generation != _generation) {
          image.dispose();
          return;
        }
        setState(() => _image = image);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null) {
      return CircleAvatar(
        radius: _iconSize / 2,
        child: const Icon(Icons.open_in_new_rounded, size: 20),
      );
    }
    return SizedBox.square(
      dimension: _iconSize,
      child: RawImage(
        image: image,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    );
  }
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
        filePath: widget.path,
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
      AppToastScope.maybeOf(context)?.show(message: error.message);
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
