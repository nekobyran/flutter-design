import 'package:flutter/material.dart';

import 'app_slider.dart';

@immutable
class AppVideoPlayerState {
  const AppVideoPlayerState({
    required this.position,
    required this.duration,
    this.playing = false,
    this.volume = 1,
    this.muted = false,
    this.playbackSpeed = 1,
    this.brightness = 0,
    this.contrast = 1,
    this.saturation = 1,
  }) : assert(volume >= 0 && volume <= 1),
       assert(playbackSpeed >= 0.25 && playbackSpeed <= 4),
       assert(brightness >= -1 && brightness <= 1),
       assert(contrast >= 0 && contrast <= 2),
       assert(saturation >= 0 && saturation <= 2);

  final Duration position;
  final Duration duration;
  final bool playing;
  final double volume;
  final bool muted;
  final double playbackSpeed;
  final double brightness;
  final double contrast;
  final double saturation;

  AppVideoPlayerState copyWith({
    Duration? position,
    Duration? duration,
    bool? playing,
    double? volume,
    bool? muted,
    double? playbackSpeed,
    double? brightness,
    double? contrast,
    double? saturation,
  }) {
    return AppVideoPlayerState(
      position: position ?? this.position,
      duration: duration ?? this.duration,
      playing: playing ?? this.playing,
      volume: volume ?? this.volume,
      muted: muted ?? this.muted,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      brightness: brightness ?? this.brightness,
      contrast: contrast ?? this.contrast,
      saturation: saturation ?? this.saturation,
    );
  }
}

class AppVideoPlayer extends StatelessWidget {
  const AppVideoPlayer({
    super.key,
    required this.state,
    required this.preview,
    required this.onPlayPause,
    required this.onSeek,
    required this.onVolumeChanged,
    required this.onMuteChanged,
    required this.onPlaybackSpeedChanged,
    required this.onBrightnessChanged,
    required this.onContrastChanged,
    required this.onSaturationChanged,
    this.onFullscreen,
    this.title,
    this.showAdjustments = true,
  });

  final AppVideoPlayerState state;
  final Widget preview;
  final VoidCallback onPlayPause;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<double> onVolumeChanged;
  final ValueChanged<bool> onMuteChanged;
  final ValueChanged<double> onPlaybackSpeedChanged;
  final ValueChanged<double> onBrightnessChanged;
  final ValueChanged<double> onContrastChanged;
  final ValueChanged<double> onSaturationChanged;
  final VoidCallback? onFullscreen;
  final String? title;
  final bool showAdjustments;

  void _openFullscreen(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (routeContext) => Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Center(
              child: AppVideoPlayer(
                state: state,
                preview: preview,
                onPlayPause: onPlayPause,
                onSeek: onSeek,
                onVolumeChanged: onVolumeChanged,
                onMuteChanged: onMuteChanged,
                onPlaybackSpeedChanged: onPlaybackSpeedChanged,
                onBrightnessChanged: onBrightnessChanged,
                onContrastChanged: onContrastChanged,
                onSaturationChanged: onSaturationChanged,
                onFullscreen: () => Navigator.of(routeContext).pop(),
                title: title,
                showAdjustments: showAdjustments,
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
    final durationMs = state.duration.inMilliseconds;
    final positionMs = state.position.inMilliseconds.clamp(0, durationMs);

    return Semantics(
      container: true,
      label: title == null ? '视频播放器' : '视频播放器：$title',
      child: Material(
        clipBehavior: Clip.antiAlias,
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: colors.inverseSurface,
                    child: ColorFiltered(
                      colorFilter: ColorFilter.matrix(
                        _mediaColorMatrix(
                          brightness: state.brightness,
                          contrast: state.contrast,
                          saturation: state.saturation,
                        ),
                      ),
                      child: preview,
                    ),
                  ),
                  Center(
                    child: IconButton.filledTonal(
                      key: const ValueKey('app-video-play-overlay'),
                      tooltip: state.playing ? '暂停' : '播放',
                      iconSize: 36,
                      onPressed: onPlayPause,
                      icon: Icon(
                        state.playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                    ),
                  ),
                  if (showAdjustments)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: IconButton.filledTonal(
                        key: const ValueKey(
                          'app-video-adjustment-panel-button',
                        ),
                        tooltip: '画面调整',
                        onPressed: () => showGeneralDialog<void>(
                          context: context,
                          barrierDismissible: true,
                          barrierLabel: '画面调整',
                          barrierColor: Colors.black.withValues(alpha: .22),
                          transitionDuration: const Duration(milliseconds: 220),
                          pageBuilder: (context, _, _) => Align(
                            alignment: Alignment.centerRight,
                            child: Material(
                              key: const ValueKey(
                                'app-video-adjustment-side-panel',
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
                                                '画面调整',
                                                style: Theme.of(
                                                  context,
                                                ).textTheme.titleMedium,
                                              ),
                                            ),
                                            IconButton(
                                              onPressed: () =>
                                                  Navigator.of(context).pop(),
                                              icon: const Icon(
                                                Icons.close_rounded,
                                              ),
                                            ),
                                          ],
                                        ),
                                        _AdjustmentSlider(
                                          label: '亮度',
                                          value: state.brightness,
                                          min: -1,
                                          max: 1,
                                          centerValue: 0,
                                          onChanged: onBrightnessChanged,
                                        ),
                                        _AdjustmentSlider(
                                          label: '对比度',
                                          value: state.contrast,
                                          min: 0,
                                          max: 2,
                                          centerValue: 1,
                                          onChanged: onContrastChanged,
                                        ),
                                        _AdjustmentSlider(
                                          label: '饱和度',
                                          value: state.saturation,
                                          min: 0,
                                          max: 2,
                                          centerValue: 1,
                                          onChanged: onSaturationChanged,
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
                    ),
                  if (title != null)
                    Positioned(
                      left: 16,
                      top: 14,
                      right: 16,
                      child: Text(
                        title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colors.onInverseSurface,
                          fontWeight: FontWeight.w700,
                          shadows: const [Shadow(blurRadius: 6)],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(_formatDuration(state.position)),
                      Expanded(
                        child: AppSlider(
                          key: const ValueKey('app-video-seek'),
                          value: durationMs == 0 ? 0 : positionMs.toDouble(),
                          max: durationMs <= 0 ? 1 : durationMs.toDouble(),
                          semanticLabel: '播放进度',
                          valueFormatter: (value) => _formatDuration(
                            Duration(milliseconds: value.round()),
                          ),
                          onChanged: durationMs <= 0
                              ? null
                              : (value) => onSeek(
                                  Duration(milliseconds: value.round()),
                                ),
                        ),
                      ),
                      Text(_formatDuration(state.duration)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      IconButton.filledTonal(
                        key: const ValueKey('app-video-play'),
                        tooltip: state.playing ? '暂停' : '播放',
                        onPressed: onPlayPause,
                        icon: Icon(
                          state.playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('app-video-mute'),
                        tooltip: state.muted ? '取消静音' : '静音',
                        onPressed: () => onMuteChanged(!state.muted),
                        icon: Icon(
                          state.muted || state.volume == 0
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                        ),
                      ),
                      SizedBox(
                        width: 148,
                        child: AppSlider(
                          key: const ValueKey('app-video-volume'),
                          value: state.volume,
                          semanticLabel: '音量',
                          valueFormatter: (value) => '${(value * 100).round()}',
                          onChanged: onVolumeChanged,
                        ),
                      ),
                      PopupMenuButton<double>(
                        key: const ValueKey('app-video-speed'),
                        tooltip: '播放速度',
                        initialValue: state.playbackSpeed,
                        onSelected: onPlaybackSpeedChanged,
                        itemBuilder: (context) => [
                          for (final speed in const [
                            0.5,
                            0.75,
                            1.0,
                            1.25,
                            1.5,
                            2.0,
                          ])
                            PopupMenuItem(value: speed, child: Text('$speed×')),
                        ],
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.speed_rounded, size: 20),
                              const SizedBox(width: 6),
                              Text('${state.playbackSpeed}×'),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('app-video-fullscreen'),
                        tooltip: '全屏',
                        onPressed:
                            onFullscreen ?? () => _openFullscreen(context),
                        icon: const Icon(Icons.fullscreen_rounded),
                      ),
                    ],
                  ),
                  if (showAdjustments) ...[
                    const SizedBox(height: 8),
                    ExpansionTile(
                      key: const ValueKey('app-video-adjustments'),
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.tune_rounded),
                      title: const Text('画面调整'),
                      subtitle: const Text('亮度、对比度、饱和度'),
                      children: [
                        _AdjustmentSlider(
                          label: '亮度',
                          value: state.brightness,
                          min: -1,
                          max: 1,
                          centerValue: 0,
                          onChanged: onBrightnessChanged,
                        ),
                        _AdjustmentSlider(
                          label: '对比度',
                          value: state.contrast,
                          min: 0,
                          max: 2,
                          centerValue: 1,
                          onChanged: onContrastChanged,
                        ),
                        _AdjustmentSlider(
                          label: '饱和度',
                          value: state.saturation,
                          min: 0,
                          max: 2,
                          centerValue: 1,
                          onChanged: onSaturationChanged,
                        ),
                      ],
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

class _AdjustmentSlider extends StatelessWidget {
  const _AdjustmentSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.centerValue,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final double centerValue;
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
            valueFormatter: (next) => '${(next * 100).round()}%',
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 52,
          child: Text(
            centerValue == 0
                ? '${(value * 100).round()}%'
                : '${(value * 100).round()}%',
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}

String _formatDuration(Duration value) {
  final totalSeconds = value.inSeconds.clamp(0, 359999);
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

List<double> _mediaColorMatrix({
  required double brightness,
  required double contrast,
  required double saturation,
}) {
  final inverseSaturation = 1 - saturation;
  const redWeight = 0.213;
  const greenWeight = 0.715;
  const blueWeight = 0.072;
  final red = redWeight * inverseSaturation;
  final green = greenWeight * inverseSaturation;
  final blue = blueWeight * inverseSaturation;
  final offset = brightness * 255 + 128 * (1 - contrast);

  return <double>[
    (red + saturation) * contrast,
    green * contrast,
    blue * contrast,
    0,
    offset,
    red * contrast,
    (green + saturation) * contrast,
    blue * contrast,
    0,
    offset,
    red * contrast,
    green * contrast,
    (blue + saturation) * contrast,
    0,
    offset,
    0,
    0,
    0,
    1,
    0,
  ];
}
