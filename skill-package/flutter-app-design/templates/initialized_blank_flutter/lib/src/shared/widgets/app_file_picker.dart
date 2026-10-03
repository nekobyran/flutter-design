import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../platform/app_file_picker_platform.dart';
import 'app_anchored_dropdown.dart';
import 'app_material_dialog.dart';

@immutable
class AppFileFilter {
  const AppFileFilter({required this.label, this.extensions = const []});

  final String label;
  final List<String> extensions;

  bool accepts(String name) {
    if (extensions.isEmpty) return true;
    final lower = name.toLowerCase();
    return extensions.any((extension) {
      final normalized = extension.startsWith('.') ? extension : '.$extension';
      return lower.endsWith(normalized.toLowerCase());
    });
  }
}

Future<AppFileEntry?> showAppFilePickerDialog(
  BuildContext context, {
  AppFileBrowserPlatform browser = const IoAppFileBrowserPlatform(),
  String? initialDirectory,
  List<AppFileFilter> filters = const [],
  String title = '选择文件',
  String cancelLabel = '取消',
  String selectLabel = '选择',
}) {
  return showAppMaterialDialog<AppFileEntry>(
    context,
    barrierDismissible: false,
    builder: (context) => _AppFilePickerDialog(
      browser: browser,
      initialDirectory: initialDirectory,
      filters: filters,
      title: title,
      cancelLabel: cancelLabel,
      selectLabel: selectLabel,
    ),
  );
}

class AppFilePickerButton extends StatefulWidget {
  const AppFilePickerButton({
    super.key,
    required this.onChanged,
    this.value,
    this.browser = const IoAppFileBrowserPlatform(),
    this.initialDirectory,
    this.filters = const [],
    this.enabled = true,
    this.browseLabel = '选择文件',
    this.emptyLabel = '未选择文件',
  });

  final AppFileEntry? value;
  final ValueChanged<AppFileEntry?> onChanged;
  final AppFileBrowserPlatform browser;
  final String? initialDirectory;
  final List<AppFileFilter> filters;
  final bool enabled;
  final String browseLabel;
  final String emptyLabel;

  @override
  State<AppFilePickerButton> createState() => _AppFilePickerButtonState();
}

class _AppFilePickerButtonState extends State<AppFilePickerButton> {
  bool _opening = false;

  Future<void> _open() async {
    if (_opening || !widget.enabled) return;
    setState(() => _opening = true);
    try {
      final selected = await showAppFilePickerDialog(
        context,
        browser: widget.browser,
        initialDirectory: widget.initialDirectory,
        filters: widget.filters,
        title: widget.browseLabel,
      );
      if (!mounted || selected == null) return;
      widget.onChanged(selected);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = widget.value;
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.browseLabel,
      value: selected?.path,
      child: Tooltip(
        message: selected?.path ?? widget.browseLabel,
        child: OutlinedButton(
          onPressed: widget.enabled && !_opening ? _open : null,
          style: OutlinedButton.styleFrom(
            alignment: AlignmentDirectional.centerStart,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            minimumSize: const Size(0, 56),
          ),
          child: Row(
            children: [
              const Icon(Icons.folder_open_rounded, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(widget.browseLabel, style: theme.textTheme.labelLarge),
                    const SizedBox(height: 2),
                    Text(
                      selected?.name ?? widget.emptyLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppFilePickerDialog extends StatefulWidget {
  const _AppFilePickerDialog({
    required this.browser,
    required this.initialDirectory,
    required this.filters,
    required this.title,
    required this.cancelLabel,
    required this.selectLabel,
  });

  final AppFileBrowserPlatform browser;
  final String? initialDirectory;
  final List<AppFileFilter> filters;
  final String title;
  final String cancelLabel;
  final String selectLabel;

  @override
  State<_AppFilePickerDialog> createState() => _AppFilePickerDialogState();
}

class _AppFilePickerDialogState extends State<_AppFilePickerDialog> {
  String? _currentPath;
  List<String> _roots = const [];
  List<AppFileEntry> _entries = const [];
  AppFileEntry? _selected;
  bool _loading = true;
  String? _error;
  int _filterIndex = 0;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    final roots = await widget.browser.rootDirectories();
    final start =
        widget.initialDirectory ?? await widget.browser.initialDirectory();
    if (!mounted) return;
    setState(() => _roots = roots);
    await _openDirectory(start);
  }

  Future<void> _openDirectory(String path) async {
    final requestId = ++_requestId;
    setState(() {
      _currentPath = path;
      _selected = null;
      _loading = true;
      _error = null;
    });
    try {
      final entries = await widget.browser.listDirectory(path);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _entries = entries;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _entries = const [];
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _goUp() async {
    final path = _currentPath;
    if (path == null) return;
    final parent = widget.browser.parentDirectory(path);
    if (parent != null) await _openDirectory(parent);
  }

  bool _accepts(AppFileEntry entry) {
    if (entry.isDirectory || widget.filters.isEmpty) return true;
    return widget.filters[_filterIndex].accepts(entry.name);
  }

  List<AppFileEntry> get _visibleEntries =>
      _entries.where(_accepts).toList(growable: false);

  void _activate(AppFileEntry entry) {
    if (entry.isDirectory) {
      unawaited(_openDirectory(entry.path));
      return;
    }
    setState(() => _selected = entry);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final compact = size.width < 720 || size.height < 620;
    final content = Shortcuts(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.backspace): _GoUpIntent(),
        SingleActivator(LogicalKeyboardKey.enter): _SelectIntent(),
      },
      child: Actions(
        actions: {
          _GoUpIntent: CallbackAction<_GoUpIntent>(onInvoke: (_) => _goUp()),
          _SelectIntent: CallbackAction<_SelectIntent>(
            onInvoke: (_) {
              if (_selected != null) Navigator.of(context).pop(_selected);
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          child: Material(
            key: const ValueKey('app-file-picker-dialog'),
            color: Theme.of(context).colorScheme.surface,
            child: SafeArea(
              child: Column(
                children: [
                  _buildHeader(context),
                  const Divider(height: 1),
                  _buildToolbar(context),
                  const Divider(height: 1),
                  Expanded(
                    child: compact
                        ? _buildDirectoryBody(context)
                        : Row(
                            children: [
                              SizedBox(width: 210, child: _buildRoots(context)),
                              const VerticalDivider(width: 1),
                              Expanded(child: _buildDirectoryBody(context)),
                            ],
                          ),
                  ),
                  const Divider(height: 1),
                  _buildFooter(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (compact) return Dialog.fullscreen(child: content);
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(width: 900, height: 640, child: content),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.only(left: 20, right: 8),
        child: Row(
          children: [
            const Icon(Icons.folder_open_rounded),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                widget.title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: widget.cancelLabel,
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbar(BuildContext context) {
    final path = _currentPath ?? '—';
    final compact = MediaQuery.sizeOf(context).width < 680;

    Widget buildPathRow() {
      return Row(
        children: [
          IconButton(
            key: const ValueKey('app-file-picker-up'),
            tooltip: '上一级',
            onPressed:
                _currentPath == null ||
                    widget.browser.parentDirectory(_currentPath!) == null
                ? null
                : _goUp,
            icon: const Icon(Icons.arrow_upward_rounded),
          ),
          IconButton(
            tooltip: '刷新',
            onPressed: _currentPath == null
                ? null
                : () => _openDirectory(_currentPath!),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              key: const ValueKey('app-file-picker-current-path'),
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                path,
                maxLines: 1,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
        ],
      );
    }

    Widget buildFilter() {
      final selectedLabel = widget.filters[_filterIndex].label;
      return AppAnchoredDropdown<int>(
        key: const ValueKey('app-file-picker-filter-menu'),
        value: _filterIndex,
        menuSpacing: 4,
        menuBorderRadius: 3,
        onSelected: (value) => setState(() {
          _filterIndex = value;
          if (_selected != null && !_accepts(_selected!)) {
            _selected = null;
          }
        }),
        items: [
          for (var index = 0; index < widget.filters.length; index++)
            AppDropdownItem<int>(
              value: index,
              label: widget.filters[index].label,
            ),
        ],
        triggerBuilder: (context, toggle, isOpen) => TextButton(
          onPressed: toggle,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(selectedLabel),
              const SizedBox(width: 2),
              AnimatedRotation(
                turns: isOpen ? 0.5 : 0,
                duration: const Duration(milliseconds: 180),
                child: const Icon(Icons.arrow_drop_down_rounded, size: 20),
              ),
            ],
          ),
        ),
      );
    }

    Widget buildRootMenu() {
      return AppAnchoredDropdown<String>(
        key: const ValueKey('app-file-picker-root-menu'),
        value: _currentPath,
        menuSpacing: 4,
        menuBorderRadius: 3,
        onSelected: _openDirectory,
        items: [
          for (final root in _roots)
            AppDropdownItem<String>(
              value: root,
              label: root,
              leading: const Icon(Icons.folder_outlined, size: 20),
            ),
        ],
        triggerBuilder: (context, toggle, isOpen) => SizedBox(
          width: 180,
          child: TextButton.icon(
            onPressed: toggle,
            icon: const Icon(Icons.storage_rounded),
            label: const Text('位置'),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: compact
          ? Column(
              children: [
                buildPathRow(),
                if (_roots.isNotEmpty || widget.filters.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (_roots.isNotEmpty) buildRootMenu(),
                      if (_roots.isNotEmpty && widget.filters.isNotEmpty)
                        const SizedBox(width: 8),
                      if (widget.filters.isNotEmpty) buildFilter(),
                    ],
                  ),
                ],
              ],
            )
          : Row(
              children: [
                Expanded(child: buildPathRow()),
                if (widget.filters.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  buildFilter(),
                ],
              ],
            ),
    );
  }

  Widget _buildRoots(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Text('位置', style: Theme.of(context).textTheme.labelLarge),
        ),
        for (final root in _roots)
          ListTile(
            dense: true,
            selected: root == _currentPath,
            leading: const Icon(Icons.storage_rounded),
            title: Text(root, maxLines: 1, overflow: TextOverflow.ellipsis),
            onTap: () => _openDirectory(root),
          ),
      ],
    );
  }

  Widget _buildDirectoryBody(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline_rounded, size: 36),
              const SizedBox(height: 12),
              const Text('当前目录不可访问'),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (_roots.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final root in _roots)
                      OutlinedButton(
                        onPressed: () => _openDirectory(root),
                        child: Text(root),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    }

    final entries = _visibleEntries;
    if (entries.isEmpty) return const Center(child: Text('此位置没有可显示的文件'));
    return ListView.builder(
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final selected = _selected?.path == entry.path;
        return ListTile(
          key: ValueKey('app-file-picker-entry-${entry.path}'),
          selected: selected,
          leading: Icon(
            entry.isDirectory ? Icons.folder_rounded : _fileIcon(entry.name),
          ),
          title: Text(entry.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: entry.isDirectory
              ? const Text('文件夹')
              : Text(_formatFileMetadata(entry)),
          trailing: entry.isDirectory
              ? const Icon(Icons.chevron_right_rounded)
              : selected
              ? const Icon(Icons.check_circle_rounded)
              : null,
          onTap: () => _activate(entry),
        );
      },
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _selected?.path ?? '未选择文件',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(width: 12),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(widget.cancelLabel),
          ),
          const SizedBox(width: 8),
          FilledButton(
            key: const ValueKey('app-file-picker-select'),
            onPressed: _selected == null
                ? null
                : () => Navigator.of(context).pop(_selected),
            child: Text(widget.selectLabel),
          ),
        ],
      ),
    );
  }

  static IconData _fileIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg')) {
      return Icons.image_outlined;
    }
    if (lower.endsWith('.mp4') || lower.endsWith('.mkv')) {
      return Icons.movie_outlined;
    }
    if (lower.endsWith('.mp3') || lower.endsWith('.flac')) {
      return Icons.audio_file_outlined;
    }
    if (lower.endsWith('.zip') || lower.endsWith('.7z')) {
      return Icons.archive_outlined;
    }
    if (lower.endsWith('.md') || lower.endsWith('.txt')) {
      return Icons.description_outlined;
    }
    return Icons.insert_drive_file_outlined;
  }

  static String _formatFileMetadata(AppFileEntry entry) {
    final bytes = entry.size;
    if (bytes == null) return '文件';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _GoUpIntent extends Intent {
  const _GoUpIntent();
}

class _SelectIntent extends Intent {
  const _SelectIntent();
}
