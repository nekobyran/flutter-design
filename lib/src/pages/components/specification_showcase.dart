import 'package:flutter/material.dart';

import '../../shared/widgets/showcase_section.dart';
import 'showcase_list.dart';

class SpecificationShowcase extends StatelessWidget {
  const SpecificationShowcase({super.key});

  static const _groups = <_RuleGroup>[
    _RuleGroup('基础与颜色', Icons.palette_outlined, [
      _Rule('桌面/移动分别设计但共享 Widget Tree 与状态', '当前应用导航'),
      _Rule('优先使用 Material 3、ColorScheme 与共享控件', '控件 / 主题'),
      _Rule('DPI 感知最小窗口与隐藏 debug 角标', '平台'),
      _Rule('Esc：浮层 → Dialog/独立路由 → 根路由编辑态 → 分类/导航回退 → 根停止', '平台 / Esc'),
      _Rule('Flutter UI 与 Rust shared core 分层', '平台'),
      _Rule('surface/container/on-* 语义颜色层级', '主题'),
      _Rule('selected/hover/focus/pressed 不改变几何', '控件'),
      _Rule('正文对比度与非颜色状态提示', '主题'),
    ]),
    _RuleGroup('控件与菜单', Icons.widgets_outlined, [
      _Rule('NavigationRail / NavigationBar 只切呈现，业务内容槽父路径稳定', '导航'),
      _Rule('横屏 NavigationRail 无内容分割线；搜索固定顶部，destinations 垂直居中', '导航'),
      _Rule('侧边栏视差：sidebar 仅移自身宽度 1/2，正文同步右移完整 sidebar 宽度；标题/返回固定', '导航 / 动效'),
      _Rule('设置主导航与主从骨架', '布局 / 设置'),
      _Rule('固定 AppPageHeader', '所有页面'),
      _Rule('48×48dp icon-only 返回按钮', '独立页面'),
      _Rule('页面主操作 FloatingActionButton', '控件'),
      _Rule('2K 菜单尺寸仅作标定；按自身内容/text scale 测量，viewport 只限上界', '菜单'),
      _Rule('菜单四角同半径并统一抗锯齿裁剪；Material 渐隐与 Divider 分区', '菜单'),
      _Rule('子菜单与父菜单边缘贴合，屏幕边缘自动翻转并保留 8dp 安全距', '菜单'),
      _Rule('桌面右键、移动长按与键盘菜单', '菜单'),
      _Rule('桌面菜单 / 移动 64dp 多选栏；全选+计数靠左，其余操作自动靠右', '多选'),
      _Rule('卡片只用于独立突出单元', '控件'),
      _Rule('54dp 分类栏与文本宽下划线', '导航'),
      _Rule('两级分类上限与第三级选择弹窗', '导航'),
      _Rule('ChoiceChip / FilterChip 筛选栏', '导航'),
      _Rule('120–240dp 页面标签栏', '导航'),
      _Rule('超过三倍视口才显示桌面滚动条', '布局'),
      _Rule('30:70 可键鼠调整分隔条', '布局'),
    ]),
    _RuleGroup('页面与主从', Icons.view_sidebar_outlined, [
      _Rule('设置根标题、分区标题和右侧值色彩层级', '设置'),
      _Rule('新页面从标准自适应样本生成', '独立页面'),
      _Rule('只有移动独立详情、宽屏并列才属于主从', '布局'),
      _Rule('横屏主栏 360/412dp、16dp 间隔与 28dp 从栏圆角', '布局'),
      _Rule('previewDetail 与 explicitDetail 分离，默认高亮不算明确选择', '布局说明'),
      _Rule('横转竖按 explicit 决定主列表/详情路由，竖转横反向收拢并保留状态', '布局说明'),
    ]),
    _RuleGroup('动效', Icons.animation_rounded, [
      _Rule(
        'Google Play 独立页：0.16W shared-axis + fade-through；push 260ms，新页首帧渐显、前后页重叠且位移像素对齐，pop 约300ms保持成功非镜像返回',
        '动效',
      ),
      _Rule('横屏主从右侧 detail 使用 220ms fade-through，禁止瞬时硬切', '动效 / 主从'),
      _Rule('4 项以内 800ms 淡入上移与 150ms 交错', '动效'),
      _Rule('重点媒体 .95→1 淡入缩放', '动效'),
      _Rule('可点击卡片 hover/focus 上移最多 4dp', '控件'),
      _Rule('自绘控件仅用于无 Material 等价的信息图形，必须有 Semantics 与 RepaintBoundary', '控件'),
      _Rule('局部状态 80–200ms', '动效'),
      _Rule('减少动态取消位移、缩放与交错', '动效 / 平台'),
    ]),
    _RuleGroup('移动端', Icons.android_rounded, [
      _Rule('Edge-to-edge 背景与 SafeArea 内容分层', '平台'),
      _Rule('真机、性能、截图使用 profile/release', '平台'),
      _Rule('60Hz 与 90/120Hz 刷新率能力覆盖', '平台'),
    ]),
    _RuleGroup('桌面端', Icons.desktop_windows_rounded, [
      _Rule('AppWindowsShell + WindowChrome + native contract 统一窗口壳', '平台'),
      _Rule('普通窗口 DWM 圆角；最大化取消、恢复重新启用', '平台 / Windows'),
      _Rule('默认窗口 1301×855dp，小屏限制到可用尺寸', '平台'),
      _Rule('无 WS_CAPTION；正文从 y=0 铺底，透明自绘顶栏 overlay 且禁止分割线', '平台 / 实时顶栏'),
      _Rule('缩放边缘 → caption 按钮 → Flutter 交互 → 拖拽区', '平台'),
      _Rule('主键/右键/Menu/Shift+F10 输入等价', '菜单 / 平台'),
      _Rule('Acrylic 成功持久化与失败回退', '平台'),
      _Rule('字体与中文 glyph 集中回退', '平台'),
      _Rule('AppEscapeDispatcher 一次消费一层且根路由不退出', '平台 / Esc'),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    final ruleCount = _groups.fold<int>(
      0,
      (sum, group) => sum + group.rules.length,
    );
    return ShowcaseList(
      children: [
        ShowcaseSection(
          title: '规范覆盖总览',
          description: '每条 flutter-app-design 规范都映射到一个实时样板、可操作演示或明确的平台能力说明。',
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              Chip(
                avatar: const Icon(
                  Icons.check_circle_outline_rounded,
                  size: 18,
                ),
                label: Text('$ruleCount 条规范已映射'),
              ),
              Chip(label: Text('${_groups.length} 个规范分组')),
              const Chip(label: Text('Windows · Android · Web')),
            ],
          ),
        ),
        for (var index = 0; index < _groups.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                initiallyExpanded: index == 0,
                leading: Icon(_groups[index].icon),
                title: Text(_groups[index].label),
                subtitle: Text('${_groups[index].rules.length} 条'),
                children: [
                  for (final rule in _groups[index].rules)
                    ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.check_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: Text(rule.label),
                      trailing: Text(
                        rule.location,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _RuleGroup {
  const _RuleGroup(this.label, this.icon, this.rules);

  final String label;
  final IconData icon;
  final List<_Rule> rules;
}

class _Rule {
  const _Rule(this.label, this.location);

  final String label;
  final String location;
}
