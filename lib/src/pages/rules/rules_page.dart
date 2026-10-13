import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/widgets/app_content_page_switcher.dart';
import '../../shared/widgets/app_page_header.dart';

@immutable
class _RuleSource {
  const _RuleSource(this.label, this.assetPath);

  final String label;
  final String assetPath;
}

const _ruleSources = <_RuleSource>[
  _RuleSource(
    '总则',
    'skill-package/flutter-app-design/references/SKILL.zh-CN.md',
  ),
  _RuleSource(
    '架构',
    'skill-package/flutter-app-design/references/architecture-theme.md',
  ),
  _RuleSource(
    '控件',
    'skill-package/flutter-app-design/references/controls-navigation.md',
  ),
  _RuleSource(
    '页面',
    'skill-package/flutter-app-design/references/pages-layout.md',
  ),
  _RuleSource(
    '动效',
    'skill-package/flutter-app-design/references/motion-core.md',
  ),
  _RuleSource(
    '手势',
    'skill-package/flutter-app-design/references/motion-gesture.md',
  ),
  _RuleSource(
    '动效配方',
    'skill-package/flutter-app-design/references/motion-recipes.md',
  ),
  _RuleSource(
    '导航动效',
    'skill-package/flutter-app-design/references/motion-navigation.md',
  ),
  _RuleSource(
    '动效审查',
    'skill-package/flutter-app-design/references/motion-review.md',
  ),
  _RuleSource(
    'Android',
    'skill-package/flutter-app-design/references/mobile.md',
  ),
  _RuleSource(
    'Windows',
    'skill-package/flutter-app-design/references/desktop.md',
  ),
  _RuleSource(
    '故障排查',
    'skill-package/flutter-app-design/references/basic-troubleshooting.md',
  ),
  _RuleSource(
    '初始化',
    'skill-package/flutter-app-design/references/initialization.md',
  ),
];

class RulesPage extends StatefulWidget {
  const RulesPage({super.key});

  @override
  State<RulesPage> createState() => _RulesPageState();
}

class _RulesPageState extends State<RulesPage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final source = _ruleSources[_selectedIndex];
    return DefaultTabController(
      length: _ruleSources.length,
      child: Column(
        children: [
          const AppPageHeader(
            title: '规则',
            subtitle: '顶部标签按 FlutterDesign 技能分区切换；正文直接显示仓库中的中文技能说明。',
          ),
          Material(
            // The source tab strip belongs to the page's background layer, so
            // it follows the scaffold color instead of introducing an opaque
            // strip between the header and the Markdown body.
            color: Theme.of(context).scaffoldBackgroundColor,
            child: TabBar(
              key: const ValueKey('rules-source-tabs'),
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              onTap: (index) {
                if (index == _selectedIndex) return;
                setState(() => _selectedIndex = index);
              },
              tabs: [for (final item in _ruleSources) Tab(text: item.label)],
            ),
          ),
          Expanded(
            child: AppContentPageSwitcher(
              child: KeyedSubtree(
                key: ValueKey('rule-source-body-${source.label}'),
                child: _RawRuleText(source: source),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RawRuleText extends StatefulWidget {
  const _RawRuleText({required this.source});

  final _RuleSource source;

  @override
  State<_RawRuleText> createState() => _RawRuleTextState();
}

class _RawRuleTextState extends State<_RawRuleText> {
  late Future<String> _text;

  Future<String> _loadSource() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final packageKey = 'packages/flutter_design/${widget.source.assetPath}';
    // Flutter prefixes dependency assets and leaves root-app assets unprefixed.
    final key = manifest.listAssets().contains(packageKey)
        ? packageKey
        : widget.source.assetPath;
    return rootBundle.loadString(key);
  }

  @override
  void initState() {
    super.initState();
    _text = _loadSource();
  }

  @override
  void didUpdateWidget(_RawRuleText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.source != oldWidget.source) _text = _loadSource();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _text,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SelectableText('读取规则原文失败：${snapshot.error}'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return SelectionArea(
          child: SingleChildScrollView(
            key: PageStorageKey('raw-rule-${widget.source.label}'),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 48),
            child: SelectableText(
              snapshot.data!,
              key: ValueKey('raw-rule-text-${widget.source.label}'),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
                height: 1.55,
              ),
            ),
          ),
        );
      },
    );
  }
}
