import 'package:flutter/material.dart';

import '../platform/app_text_scale_preferences.dart';
import 'app_slider_overlay.dart';

/// Reusable global text-size setting. The host owns the preference controller.
class AppTextScaleSetting extends StatelessWidget {
  const AppTextScaleSetting({
    super.key,
    required this.scale,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final double scale;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('文字大小', style: Theme.of(context).textTheme.titleMedium),
            Text(
              '${(scale * 100).round()}%',
              key: const ValueKey('app-text-scale-percentage'),
            ),
            TextButton(
              key: const ValueKey('app-text-scale-reset'),
              onPressed: scale == AppTextScalePreferences.defaultScale
                  ? null
                  : () {
                      onChanged(AppTextScalePreferences.defaultScale);
                      onChangeEnd(AppTextScalePreferences.defaultScale);
                    },
              child: const Text('恢复默认'),
            ),
          ],
        ),
        Text(
          '调整所有页面的文字大小，系统文字设置仍会生效',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        AppSliderOverlay(
          child: Slider(
            key: const ValueKey('app-text-scale-slider'),
            value: scale,
            min: AppTextScalePreferences.minScale,
            max: AppTextScalePreferences.maxScale,
            divisions: 14,
            label: '${(scale * 100).round()}%',
            semanticFormatterCallback: (value) => '${(value * 100).round()}%',
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
          ),
        ),
      ],
    ),
  );
}
