import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/shared/widgets/adaptive_master_detail_layout.dart';
import 'package:flutter_design/src/shared/widgets/showcase_section.dart';
import 'package:flutter_design/src/theme/app_page_transitions.dart';
import 'package:flutter_design/src/theme/app_ui_tokens.dart';

void main() {
  test(
    'independent page transition keeps the calibrated shared-axis contract',
    () {
      const transitions = AppIndependentPageTransitionsBuilder();
      expect(transitions.transitionDuration, const Duration(milliseconds: 260));
      expect(
        transitions.reverseTransitionDuration,
        const Duration(milliseconds: 300),
      );
      expect(appIndependentPageTranslationFraction, 0.16);
      expect(appIndependentPageOutgoingFadeCompletion, 0.58);
      expect(appIndependentPageIncomingFadeStart, 0.0);
      expect(appIndependentPageIncomingFadeCompletion, 0.85);
      expect(appIndependentPagePopForegroundMotionCompletion, 0.22);
      expect(appIndependentPagePopForegroundFadeCompletion, 0.26);
      expect(appIndependentPagePopBackgroundFadeStart, 0.15);
      expect(appIndependentPagePopBackgroundFadeCompletion, 1.0);
    },
  );

  testWidgets('independent page slide snaps text to physical pixels', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(300, 120);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            key: ValueKey('snapped-container'),
            width: 101,
            height: 20,
            child: AppPixelSnappedSlideTransition(
              position: AlwaysStoppedAnimation(Offset(0.005, 0)),
              child: SizedBox.expand(key: ValueKey('snapped-text-page')),
            ),
          ),
        ),
      ),
    );

    final left = tester
        .getTopLeft(find.byKey(const ValueKey('snapped-text-page')))
        .dx;
    final containerLeft = tester
        .getTopLeft(find.byKey(const ValueKey('snapped-container')))
        .dx;
    expect(left - containerLeft, closeTo(0.5, 0.001));
  });

  test('every current showcase section has an explicit usage standard', () {
    const titles = <String>[
      'Material 3 按钮层级',
      '选择、范围与输入',
      '自绘控件',
      '独立可点击卡片',
      '页面级主操作',
      '自适应动作菜单',
      '官方 Material 改进弹窗',
      '定位与分区',
      '可操作选择列表',
      '固定底部批量操作',
      '动作区与可访问性',
      '自适应主导航',
      '侧边栏控件',
      '一级分类栏',
      '筛选标签栏',
      '页面标签栏',
      '第三级进入选择弹窗',
      '可调整主从布局',
      '独立滚动与滚动条阈值',
      '表面层级与标题所有权',
      '独立页面 Google Play 转场',
      '同路由内容替换',
      '列表淡入上移',
      '媒体淡入缩放',
      '局部状态与减少动态',
      '当前运行平台',
      'Windows 桌面规范',
      'Windows 尺寸令牌',
      'Android 移动规范',
      'Flutter / Rust 分层',
      '规范覆盖总览',
    ];
    for (final title in titles) {
      expect(
        ShowcaseUsageStandard.hasExplicit(title),
        isTrue,
        reason: '$title must declare its own usage standard',
      );
    }
  });

  test('Animeko desktop layout tokens stay aligned', () {
    expect(AppUiTokens.windowsDefaultWidth, 1301);
    expect(AppUiTokens.windowsDefaultHeight, 855);
    expect(AppAdaptiveMasterDetailLayout.defaultMasterWidthFor(839), 360);
    expect(AppAdaptiveMasterDetailLayout.defaultMasterWidthFor(840), 360);
    expect(AppAdaptiveMasterDetailLayout.defaultMasterWidthFor(1199), 360);
    expect(AppAdaptiveMasterDetailLayout.defaultMasterWidthFor(1200), 412);
  });
}
