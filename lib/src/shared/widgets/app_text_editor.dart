import 'package:flutter/material.dart';

class AppTextEditor extends StatefulWidget {
  const AppTextEditor({
    super.key,
    this.initialText = '',
    this.title = '文本编辑器',
    this.onChanged,
    this.onSave,
    this.readOnly = false,
    this.saveEnabled = true,
    this.maxHistory = 100,
  }) : assert(maxHistory > 0);

  final String initialText;
  final String title;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSave;
  final bool readOnly;
  final bool saveEnabled;
  final int maxHistory;

  @override
  State<AppTextEditor> createState() => _AppTextEditorState();
}

class _AppTextEditorState extends State<AppTextEditor> {
  late final TextEditingController _controller;
  late String _lastValue;
  final List<String> _undo = <String>[];
  final List<String> _redo = <String>[];

  @override
  void initState() {
    super.initState();
    _lastValue = widget.initialText;
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void didUpdateWidget(AppTextEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialText != widget.initialText &&
        _controller.text == oldWidget.initialText) {
      _replaceText(widget.initialText, notify: false);
      _undo.clear();
      _redo.clear();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _recordUserChange(String value) {
    if (value == _lastValue) return;
    _undo.add(_lastValue);
    if (_undo.length > widget.maxHistory) _undo.removeAt(0);
    _redo.clear();
    _lastValue = value;
    widget.onChanged?.call(value);
    setState(() {});
  }

  void _replaceText(String value, {bool notify = true}) {
    _controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    _lastValue = value;
    if (notify) widget.onChanged?.call(value);
  }

  void _undoChange() {
    if (_undo.isEmpty || widget.readOnly) return;
    final previous = _undo.removeLast();
    _redo.add(_controller.text);
    _replaceText(previous);
    setState(() {});
  }

  void _redoChange() {
    if (_redo.isEmpty || widget.readOnly) return;
    final next = _redo.removeLast();
    _undo.add(_controller.text);
    _replaceText(next);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = _controller.text;
    final lineCount = text.isEmpty ? 1 : '\n'.allMatches(text).length + 1;

    return Semantics(
      container: true,
      label: widget.title,
      child: Material(
        color: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              child: Row(
                children: [
                  const Icon(Icons.edit_note_rounded),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('app-text-editor-undo'),
                    tooltip: '撤销',
                    onPressed: _undo.isEmpty || widget.readOnly
                        ? null
                        : _undoChange,
                    icon: const Icon(Icons.undo_rounded),
                  ),
                  IconButton(
                    key: const ValueKey('app-text-editor-redo'),
                    tooltip: '重做',
                    onPressed: _redo.isEmpty || widget.readOnly
                        ? null
                        : _redoChange,
                    icon: const Icon(Icons.redo_rounded),
                  ),
                  if (widget.onSave != null)
                    IconButton.filledTonal(
                      key: const ValueKey('app-text-editor-save'),
                      tooltip: '保存',
                      onPressed: widget.saveEnabled
                          ? () => widget.onSave!(_controller.text)
                          : null,
                      icon: const Icon(Icons.save_outlined),
                    ),
                ],
              ),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            SizedBox(
              height: 420,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    key: const ValueKey('app-text-editor-line-numbers'),
                    width: 52,
                    color: colors.surfaceContainer,
                    padding: const EdgeInsets.only(top: 18, right: 10),
                    alignment: Alignment.topRight,
                    child: Text(
                      List.generate(
                        lineCount,
                        (index) => '${index + 1}',
                      ).join('\n'),
                      textAlign: TextAlign.right,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontFamily: 'monospace',
                        height: 1.5,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  VerticalDivider(width: 1, color: colors.outlineVariant),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('app-text-editor-field'),
                      controller: _controller,
                      readOnly: widget.readOnly,
                      expands: true,
                      minLines: null,
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      onChanged: _recordUserChange,
                      textAlignVertical: TextAlignVertical.top,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontFamily: 'monospace',
                        height: 1.5,
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.all(18),
                        hintText: '输入文本…',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Row(
                children: [
                  Text(
                    widget.readOnly ? '只读' : '可编辑',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$lineCount 行 · ${text.length} 字符',
                    key: const ValueKey('app-text-editor-status'),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
