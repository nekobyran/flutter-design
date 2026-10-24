import 'package:flutter/material.dart';

import '../platform/app_rules_export.dart';
import '../rules/app_rules_catalog.dart';
import '../rules/app_rules_controller.dart';
import 'adaptive_master_detail_layout.dart';
import 'app_material_dialog.dart';
import 'app_page_header.dart';
import 'app_text_editor.dart';
import 'app_toast.dart';

/// Package-level rules browser, editor and exporter.
///
/// Apps can embed this widget directly. The showcase page stays a thin
/// wrapper so rule browsing, editing, persistence and export remain part of
/// the reusable public package surface.
class AppRulesEditor extends StatefulWidget {
  const AppRulesEditor({super.key, this.controller});

  /// Injected by tests; the showcase uses the default package controller.
  final AppRulesController? controller;

  @override
  State<AppRulesEditor> createState() => _AppRulesEditorState();
}

class _AppRulesEditorState extends State<AppRulesEditor> {
  late final AppRulesController _controller =
      widget.controller ?? AppRulesController();
  late final bool _ownsController = widget.controller == null;
  final TextEditingController _search = TextEditingController();
  final GlobalKey _masterKey = GlobalKey(debugLabel: 'rules-master');
  final GlobalKey _detailKey = GlobalKey(debugLabel: 'rules-detail');
  bool _showNarrowDetail = false;
  bool _lastLayoutWasWide = false;

  @override
  void initState() {
    super.initState();
    if (_controller.catalog == null && !_controller.loading) {
      _controller.load();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Column(
          children: [
            AppPageHeader(
              title: '规则',
              subtitle: '查看、编辑并导出全部组件与插件的真实使用要求；编辑仅保存在本机。',
              actions: [
                FilledButton.tonalIcon(
                  key: const ValueKey('rules-export-all'),
                  onPressed: _controller.catalog == null ? null : _exportAll,
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('导出全部'),
                ),
              ],
            ),
            Expanded(child: _buildBody(context)),
          ],
        );
      },
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_controller.loading && _controller.catalog == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_controller.error != null && _controller.catalog == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '读取规则目录失败：${_controller.error}',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: _controller.load,
                child: const Text('重试'),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.maxWidth >=
            AppAdaptiveMasterDetailLayout.breakpointFor(context);
        final wasWide = _lastLayoutWasWide;
        _lastLayoutWasWide = wide;
        if (!wide && wasWide) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !_showNarrowDetail) {
              setState(() => _showNarrowDetail = true);
            }
          });
        }
        final master = _RuleMaster(
          key: _masterKey,
          controller: _controller,
          search: _search,
          onSelect: _selectSubject,
        );
        final detail = _RuleDetail(
          key: _detailKey,
          controller: _controller,
          onBack: () => setState(() => _showNarrowDetail = false),
          showBack: !wide,
          onSaved: () {
            if (mounted) _toast('规则已保存到本机，导出会包含本次修改。');
          },
          onSaveDraft: (text) => _saveDraftWithFeedback(text),
          onSelectRule: _selectRule,
        );
        if (wide) {
          return AppAdaptiveMasterDetailLayout(
            masterKey: const ValueKey('rules-master-pane'),
            detailKey: const ValueKey('rules-detail-pane'),
            master: master,
            detail: detail,
          );
        }
        final showDetail = _showNarrowDetail || wasWide;
        return Stack(
          fit: StackFit.expand,
          children: [
            Offstage(offstage: showDetail, child: master),
            Offstage(offstage: !showDetail, child: detail),
          ],
        );
      },
    );
  }

  Future<void> _exportAll() async {
    if (_controller.hasUnsavedChanges) {
      final choice = await showAppMaterialDialog<_ExportChoice>(
        context,
        builder: (context) => AppMaterialDialog(
          key: const ValueKey('rules-export-draft-dialog'),
          title: const Text('当前规则有未保存编辑'),
          content: const Text('导出 bundle 默认只包含已保存的编辑。请选择如何处理当前草稿。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('取消'),
            ),
            TextButton(
              key: const ValueKey('rules-export-saved-only'),
              onPressed: () =>
                  Navigator.of(context).pop(_ExportChoice.savedOnly),
              child: const Text('仅导出已保存'),
            ),
            FilledButton(
              key: const ValueKey('rules-export-save-first'),
              onPressed: () =>
                  Navigator.of(context).pop(_ExportChoice.saveAndExport),
              child: const Text('保存并导出'),
            ),
          ],
        ),
      );
      if (choice == null || choice == _ExportChoice.cancel) return;
      if (choice == _ExportChoice.saveAndExport) {
        final saved = await _saveDraftWithFeedback();
        if (!saved) return;
      }
    }
    try {
      final result = await _controller.exportAll();
      if (!mounted) return;
      _toast(
        result.isBrowserDownload
            ? '已下载 ${result.destination}'
            : '已导出到 ${result.destination}',
        title: '规则 bundle 已生成',
      );
    } on AppRulesExportCancelled {
      if (!mounted) return;
      _toast('已取消导出，未写入文件。', title: '导出取消');
    } catch (error) {
      if (!mounted) return;
      _toast('导出失败：$error', title: '导出失败');
      await showAppMaterialDialog<void>(
        context,
        builder: (context) => AppMaterialDialog(
          key: const ValueKey('rules-export-error-dialog'),
          title: const Text('规则导出失败'),
          content: SelectableText('没有写出可交付文件。请检查目标目录权限或存储空间后重试。\n\n$error'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('关闭'),
            ),
          ],
        ),
      );
    }
  }

  Future<bool> _saveDraftWithFeedback([String? text]) async {
    try {
      await _controller.saveDraft(text);
      return true;
    } catch (error, stackTrace) {
      debugPrint('保存规则失败: $error\n$stackTrace');
      if (!mounted) return false;
      _toast('保存失败：$error', title: '规则保存失败');
      await showAppMaterialDialog<void>(
        context,
        builder: (context) => AppMaterialDialog(
          key: const ValueKey('rules-save-error-dialog'),
          title: const Text('规则保存失败'),
          content: SelectableText(
            '本次规则没有写入本机存储，草稿仍保留在当前编辑器中。'
            '请检查存储权限或可用空间后重试。\n\n$error',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('关闭'),
            ),
          ],
        ),
      );
      return false;
    }
  }

  Future<void> _selectSubject(AppRuleSubject subject) async {
    if (_controller.selectedSubject?.id != subject.id) {
      final canContinue = await _resolveUnsavedDraft();
      if (!canContinue) return;
      _controller.selectSubject(subject.id);
    }
    setState(() => _showNarrowDetail = true);
  }

  Future<void> _selectRule(AppRuleDefinition rule) async {
    if (_controller.selectedRule?.id == rule.id) return;
    final canContinue = await _resolveUnsavedDraft();
    if (!canContinue) return;
    _controller.selectRule(rule.id);
  }

  Future<bool> _resolveUnsavedDraft() async {
    if (!_controller.hasUnsavedChanges) return true;
    final choice = await showAppMaterialDialog<_DraftChoice>(
      context,
      builder: (context) => AppMaterialDialog(
        key: const ValueKey('rules-draft-dialog'),
        title: const Text('未保存的规则编辑'),
        content: const Text('切换后会丢失当前草稿。请先保存、明确放弃，或取消切换。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(_DraftChoice.cancel),
            child: const Text('取消'),
          ),
          TextButton(
            key: const ValueKey('rules-draft-discard'),
            onPressed: () => Navigator.of(context).pop(_DraftChoice.discard),
            child: const Text('放弃编辑'),
          ),
          FilledButton(
            key: const ValueKey('rules-draft-save'),
            onPressed: () => Navigator.of(context).pop(_DraftChoice.save),
            child: const Text('保存并继续'),
          ),
        ],
      ),
    );
    if (choice == null || choice == _DraftChoice.cancel) return false;
    if (choice == _DraftChoice.save) {
      await _controller.saveDraft();
      _toast('当前规则已保存。');
    }
    return true;
  }

  void _toast(String message, {String title = '通知'}) {
    AppToastScope.maybeOf(context)?.show(message: message, title: title);
  }
}

enum _DraftChoice { save, discard, cancel }

enum _ExportChoice { saveAndExport, savedOnly, cancel }

class _RuleMaster extends StatelessWidget {
  const _RuleMaster({
    super.key,
    required this.controller,
    required this.search,
    required this.onSelect,
  });

  final AppRulesController controller;
  final TextEditingController search;
  final ValueChanged<AppRuleSubject> onSelect;

  @override
  Widget build(BuildContext context) {
    final subjects = controller.visibleSubjects;
    final catalog = controller.catalog;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: TextField(
            key: const ValueKey('rules-search-field'),
            controller: search,
            onChanged: controller.setQuery,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: '搜索组件、插件、规则 ID 或要求正文',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            children: [
              _KindChip(
                key: const ValueKey('rules-filter-all'),
                label: '全部',
                selected: controller.kindFilter == null,
                onSelected: () => controller.setKindFilter(null),
              ),
              _KindChip(
                key: const ValueKey('rules-filter-components'),
                label: '组件',
                selected: controller.kindFilter == AppRuleSubjectKind.component,
                onSelected: () =>
                    controller.setKindFilter(AppRuleSubjectKind.component),
              ),
              _KindChip(
                key: const ValueKey('rules-filter-plugins'),
                label: '插件',
                selected: controller.kindFilter == AppRuleSubjectKind.plugin,
                onSelected: () =>
                    controller.setKindFilter(AppRuleSubjectKind.plugin),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Text(
            '${subjects.length} 项 · ${catalog?.rules.length ?? 0} 条唯一规则'
            '${controller.editedRuleCount == 0 ? '' : ' · ${controller.editedRuleCount} 条已编辑'}',
            key: const ValueKey('rules-result-count'),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: subjects.isEmpty
              ? const Center(child: Text('没有匹配的组件或插件。'))
              : ListView.builder(
                  key: const ValueKey('rules-subject-list'),
                  itemCount: subjects.length,
                  itemBuilder: (context, index) {
                    final subject = subjects[index];
                    final selected =
                        controller.selectedSubject?.id == subject.id;
                    final subjectRules = controller.catalog!.rulesFor(subject);
                    final edited = subjectRules.any((rule) => rule.edited);
                    return ListTile(
                      key: ValueKey('rule-subject-${subject.id}'),
                      selected: selected,
                      title: Text(subject.chineseName),
                      subtitle: Text(
                        '${subject.englishName} · ${subject.version} · '
                        '${subjectRules.length} 条要求',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: edited
                          ? const Icon(
                              Icons.edit_note_rounded,
                              semanticLabel: '含本机编辑',
                            )
                          : null,
                      onTap: () => onSelect(subject),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _KindChip extends StatelessWidget {
  const _KindChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

class _RuleDetail extends StatelessWidget {
  const _RuleDetail({
    super.key,
    required this.controller,
    required this.onSaved,
    required this.onSaveDraft,
    required this.onSelectRule,
    required this.showBack,
    this.onBack,
  });

  final AppRulesController controller;
  final VoidCallback onSaved;
  final Future<bool> Function(String text) onSaveDraft;
  final ValueChanged<AppRuleDefinition> onSelectRule;
  final bool showBack;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final subject = controller.selectedSubject;
    if (subject == null) {
      return const Center(child: Text('从左侧选择组件或插件。'));
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final rules = controller.selectedRules;
    final selectedRule = controller.selectedRule;
    return SingleChildScrollView(
      key: const ValueKey('rules-detail-scroll'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showBack)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const ValueKey('rules-back-to-list'),
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('返回列表'),
              ),
            ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                subject.chineseName,
                key: const ValueKey('rules-subject-title'),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Chip(label: Text(subject.englishName)),
              Chip(label: Text('v${subject.version}')),
              Chip(label: Text(subject.category)),
            ],
          ),
          const SizedBox(height: 10),
          SelectableText(
            subject.usage,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
          ),
          const SizedBox(height: 8),
          SelectableText(
            subject.sourcePath,
            style: theme.textTheme.bodySmall?.copyWith(
              fontFamily: 'monospace',
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '${rules.length} 条适用要求',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          for (final rule in rules)
            _RuleCard(
              key: ValueKey('rule-card-${rule.id}'),
              rule: rule,
              selected: selectedRule?.id == rule.id,
              onTap: () => onSelectRule(rule),
            ),
          if (selectedRule != null) ...[
            const SizedBox(height: 18),
            AppTextEditor(
              key: ValueKey('rule-editor-${selectedRule.id}'),
              title: '编辑 ${selectedRule.id}',
              initialText: controller.draft ?? selectedRule.text,
              onChanged: controller.updateDraft,
              saveEnabled: controller.hasUnsavedChanges,
              onSave: (text) async {
                final saved = await onSaveDraft(text);
                if (saved) onSaved();
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    selectedRule.edited
                        ? '本机已编辑；原始要求仍保留在导出 bundle 中。'
                        : '当前与包内原始要求一致。',
                    key: const ValueKey('rule-editor-state'),
                  ),
                ),
                TextButton(
                  key: const ValueKey('rule-reset'),
                  onPressed: selectedRule.edited
                      ? () async {
                          await controller.resetSelectedRule();
                          onSaved();
                        }
                      : null,
                  child: const Text('恢复本规则原文'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    super.key,
    required this.rule,
    required this.selected,
    required this.onTap,
  });

  final AppRuleDefinition rule;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected
            ? colors.secondaryContainer
            : colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      rule.section,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(rule.id),
                    ),
                    if (rule.edited)
                      Chip(
                        key: ValueKey('rule-edited-${rule.id}'),
                        visualDensity: VisualDensity.compact,
                        avatar: const Icon(Icons.edit_note_rounded, size: 16),
                        label: const Text('已编辑'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SelectableText(
                  rule.text,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
                ),
                const SizedBox(height: 8),
                Text(
                  rule.source,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontFamily: 'monospace',
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
