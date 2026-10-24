import 'package:flutter/material.dart';

import 'app_slider.dart';

@immutable
class AppImageEditState {
  const AppImageEditState({
    this.rotationQuarterTurns = 0,
    this.cropInset = 0,
    this.cropAspectRatio,
    this.zoom = 1,
    this.brightness = 0,
    this.contrast = 1,
    this.saturation = 1,
  }) : assert(cropInset >= 0 && cropInset <= 0.35),
       assert(cropAspectRatio == null || cropAspectRatio > 0),
       assert(zoom >= 1 && zoom <= 4),
       assert(brightness >= -1 && brightness <= 1),
       assert(contrast >= 0 && contrast <= 2),
       assert(saturation >= 0 && saturation <= 2);

  final int rotationQuarterTurns;
  final double cropInset;
  final double? cropAspectRatio;
  final double zoom;
  final double brightness;
  final double contrast;
  final double saturation;

  AppImageEditState copyWith({
    int? rotationQuarterTurns,
    double? cropInset,
    double? cropAspectRatio,
    bool clearCropAspectRatio = false,
    double? zoom,
    double? brightness,
    double? contrast,
    double? saturation,
  }) {
    return AppImageEditState(
      rotationQuarterTurns: rotationQuarterTurns ?? this.rotationQuarterTurns,
      cropInset: cropInset ?? this.cropInset,
      cropAspectRatio: clearCropAspectRatio
          ? null
          : cropAspectRatio ?? this.cropAspectRatio,
      zoom: zoom ?? this.zoom,
      brightness: brightness ?? this.brightness,
      contrast: contrast ?? this.contrast,
      saturation: saturation ?? this.saturation,
    );
  }
}

class AppImageViewerEditor extends StatelessWidget {
  const AppImageViewerEditor({
    super.key,
    required this.state,
    required this.image,
    required this.onChanged,
    this.onApply,
    this.onReset,
    this.title = '图片查看器',
  });

  final AppImageEditState state;
  final Widget image;
  final ValueChanged<AppImageEditState> onChanged;
  final ValueChanged<AppImageEditState>? onApply;
  final VoidCallback? onReset;
  final String title;

  void _setAspectRatio(double? ratio) {
    onChanged(
      ratio == null
          ? state.copyWith(clearCropAspectRatio: true)
          : state.copyWith(cropAspectRatio: ratio),
    );
  }

  void _openFullscreen(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (routeContext) => Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Center(
              child: AppImageViewerEditor(
                state: state,
                image: image,
                onChanged: onChanged,
                onApply: onApply,
                onReset: onReset,
                title: title,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final previewRatio = state.cropAspectRatio ?? 4 / 3;

    return Semantics(
      container: true,
      label: '$title，支持裁剪、旋转、缩放和调色',
      child: Material(
        clipBehavior: Clip.antiAlias,
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('app-image-rotate-left'),
                    tooltip: '向左旋转 90°',
                    onPressed: () => onChanged(
                      state.copyWith(
                        rotationQuarterTurns: state.rotationQuarterTurns - 1,
                      ),
                    ),
                    icon: const Icon(Icons.rotate_left_rounded),
                  ),
                  IconButton(
                    key: const ValueKey('app-image-rotate-right'),
                    tooltip: '向右旋转 90°',
                    onPressed: () => onChanged(
                      state.copyWith(
                        rotationQuarterTurns: state.rotationQuarterTurns + 1,
                      ),
                    ),
                    icon: const Icon(Icons.rotate_right_rounded),
                  ),
                  IconButton(
                    key: const ValueKey('app-image-adjustment-panel-button'),
                    tooltip: '图像调整',
                    onPressed: () => showGeneralDialog<void>(
                      context: context,
                      barrierDismissible: true,
                      barrierLabel: '图像调整',
                      barrierColor: Colors.black.withValues(alpha: .22),
                      transitionDuration: const Duration(milliseconds: 220),
                      pageBuilder: (context, _, _) => Align(
                        alignment: Alignment.centerRight,
                        child: Material(
                          key: const ValueKey(
                            'app-image-adjustment-side-panel',
                          ),
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: const BorderRadius.horizontal(
                            left: Radius.circular(24),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: SafeArea(
                            child: SizedBox(
                              width: 320,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  16,
                                  20,
                                  24,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '图像调整',
                                            style: Theme.of(
                                              context,
                                            ).textTheme.titleMedium,
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () =>
                                              Navigator.of(context).pop(),
                                          icon: const Icon(Icons.close_rounded),
                                        ),
                                      ],
                                    ),
                                    _ImageEditSlider(
                                      label: '裁剪',
                                      value: state.cropInset,
                                      min: 0,
                                      max: 0.35,
                                      display:
                                          '${(state.cropInset * 100).round()}%',
                                      onChanged: (value) => onChanged(
                                        state.copyWith(cropInset: value),
                                      ),
                                    ),
                                    _ImageEditSlider(
                                      label: '缩放',
                                      value: state.zoom,
                                      min: 1,
                                      max: 4,
                                      display:
                                          '${state.zoom.toStringAsFixed(1)}×',
                                      onChanged: (value) => onChanged(
                                        state.copyWith(zoom: value),
                                      ),
                                    ),
                                    _ImageEditSlider(
                                      label: '亮度',
                                      value: state.brightness,
                                      min: -1,
                                      max: 1,
                                      display:
                                          '${(state.brightness * 100).round()}%',
                                      onChanged: (value) => onChanged(
                                        state.copyWith(brightness: value),
                                      ),
                                    ),
                                    _ImageEditSlider(
                                      label: '对比度',
                                      value: state.contrast,
                                      min: 0,
                                      max: 2,
                                      display:
                                          '${(state.contrast * 100).round()}%',
                                      onChanged: (value) => onChanged(
                                        state.copyWith(contrast: value),
                                      ),
                                    ),
                                    _ImageEditSlider(
                                      label: '饱和度',
                                      value: state.saturation,
                                      min: 0,
                                      max: 2,
                                      display:
                                          '${(state.saturation * 100).round()}%',
                                      onChanged: (value) => onChanged(
                                        state.copyWith(saturation: value),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      transitionBuilder: (context, animation, _, child) =>
                          SlideTransition(
                            position:
                                Tween<Offset>(
                                  begin: const Offset(1, 0),
                                  end: Offset.zero,
                                ).animate(
                                  CurvedAnimation(
                                    parent: animation,
                                    curve: Curves.easeOutCubic,
                                  ),
                                ),
                            child: child,
                          ),
                    ),
                    icon: const Icon(Icons.tune_rounded),
                  ),
                  IconButton(
                    key: const ValueKey('app-image-fullscreen'),
                    tooltip: '全屏',
                    onPressed: () => _openFullscreen(context),
                    icon: const Icon(Icons.fullscreen_rounded),
                  ),
                  IconButton(
                    key: const ValueKey('app-image-reset'),
                    tooltip: '重置',
                    onPressed: onReset,
                    icon: const Icon(Icons.restart_alt_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: AspectRatio(
                    aspectRatio: previewRatio,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final inset =
                            constraints.biggest.shortestSide * state.cropInset;
                        return ColoredBox(
                          color: colors.inverseSurface,
                          child: Padding(
                            padding: EdgeInsets.all(inset),
                            child: ClipRect(
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ColorFiltered(
                                    colorFilter: ColorFilter.matrix(
                                      _imageColorMatrix(state),
                                    ),
                                    child: Transform.scale(
                                      scale: state.zoom,
                                      child: RotatedBox(
                                        quarterTurns:
                                            state.rotationQuarterTurns,
                                        child: image,
                                      ),
                                    ),
                                  ),
                                  const _CropGrid(),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('裁剪比例', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('自由'),
                        selected: state.cropAspectRatio == null,
                        onSelected: (_) => _setAspectRatio(null),
                      ),
                      ChoiceChip(
                        label: const Text('1:1'),
                        selected: state.cropAspectRatio == 1,
                        onSelected: (_) => _setAspectRatio(1),
                      ),
                      ChoiceChip(
                        label: const Text('4:3'),
                        selected: state.cropAspectRatio == 4 / 3,
                        onSelected: (_) => _setAspectRatio(4 / 3),
                      ),
                      ChoiceChip(
                        label: const Text('16:9'),
                        selected: state.cropAspectRatio == 16 / 9,
                        onSelected: (_) => _setAspectRatio(16 / 9),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _ImageEditSlider(
                    key: const ValueKey('app-image-crop'),
                    label: '裁剪',
                    value: state.cropInset,
                    min: 0,
                    max: 0.35,
                    display: '${(state.cropInset * 100).round()}%',
                    onChanged: (value) =>
                        onChanged(state.copyWith(cropInset: value)),
                  ),
                  _ImageEditSlider(
                    key: const ValueKey('app-image-zoom'),
                    label: '缩放',
                    value: state.zoom,
                    min: 1,
                    max: 4,
                    display: '${state.zoom.toStringAsFixed(1)}×',
                    onChanged: (value) =>
                        onChanged(state.copyWith(zoom: value)),
                  ),
                  _ImageEditSlider(
                    key: const ValueKey('app-image-brightness'),
                    label: '亮度',
                    value: state.brightness,
                    min: -1,
                    max: 1,
                    display: '${(state.brightness * 100).round()}%',
                    onChanged: (value) =>
                        onChanged(state.copyWith(brightness: value)),
                  ),
                  _ImageEditSlider(
                    key: const ValueKey('app-image-contrast'),
                    label: '对比度',
                    value: state.contrast,
                    min: 0,
                    max: 2,
                    display: '${(state.contrast * 100).round()}%',
                    onChanged: (value) =>
                        onChanged(state.copyWith(contrast: value)),
                  ),
                  _ImageEditSlider(
                    key: const ValueKey('app-image-saturation'),
                    label: '饱和度',
                    value: state.saturation,
                    min: 0,
                    max: 2,
                    display: '${(state.saturation * 100).round()}%',
                    onChanged: (value) =>
                        onChanged(state.copyWith(saturation: value)),
                  ),
                  if (onApply != null) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        key: const ValueKey('app-image-apply'),
                        onPressed: () => onApply!(state),
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('应用编辑'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImageEditSlider extends StatelessWidget {
  const _ImageEditSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.display,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final String display;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 72, child: Text(label)),
        Expanded(
          child: AppSlider(
            value: value,
            min: min,
            max: max,
            semanticLabel: label,
            valueFormatter: (_) => display,
            onChanged: onChanged,
          ),
        ),
        SizedBox(width: 58, child: Text(display, textAlign: TextAlign.end)),
      ],
    );
  }
}

class _CropGrid extends StatelessWidget {
  const _CropGrid();

  @override
  Widget build(BuildContext context) {
    final lineColor = Theme.of(
      context,
    ).colorScheme.onInverseSurface.withValues(alpha: 0.7);
    return IgnorePointer(
      child: Stack(
        children: [
          for (final fraction in const [1 / 3, 2 / 3]) ...[
            Align(
              alignment: Alignment(fraction * 2 - 1, 0),
              child: FractionallySizedBox(
                widthFactor: 0.0025,
                heightFactor: 1,
                child: ColoredBox(color: lineColor),
              ),
            ),
            Align(
              alignment: Alignment(0, fraction * 2 - 1),
              child: FractionallySizedBox(
                widthFactor: 1,
                heightFactor: 0.0025,
                child: ColoredBox(color: lineColor),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

List<double> _imageColorMatrix(AppImageEditState state) {
  final inverseSaturation = 1 - state.saturation;
  const redWeight = 0.213;
  const greenWeight = 0.715;
  const blueWeight = 0.072;
  final red = redWeight * inverseSaturation;
  final green = greenWeight * inverseSaturation;
  final blue = blueWeight * inverseSaturation;
  final offset = state.brightness * 255 + 128 * (1 - state.contrast);

  return <double>[
    (red + state.saturation) * state.contrast,
    green * state.contrast,
    blue * state.contrast,
    0,
    offset,
    red * state.contrast,
    (green + state.saturation) * state.contrast,
    blue * state.contrast,
    0,
    offset,
    red * state.contrast,
    green * state.contrast,
    (blue + state.saturation) * state.contrast,
    0,
    offset,
    0,
    0,
    0,
    1,
    0,
  ];
}
