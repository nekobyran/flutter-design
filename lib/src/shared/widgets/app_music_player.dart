import 'package:flutter/material.dart';

import 'app_slider.dart';

enum AppMusicRepeatMode { off, all, one }

@immutable
class AppMusicPlayerState {
  const AppMusicPlayerState({
    required this.title,
    required this.artist,
    required this.position,
    required this.duration,
    this.playing = false,
    this.volume = 1,
    this.shuffle = false,
    this.repeatMode = AppMusicRepeatMode.off,
  }) : assert(volume >= 0 && volume <= 1);

  final String title;
  final String artist;
  final Duration position;
  final Duration duration;
  final bool playing;
  final double volume;
  final bool shuffle;
  final AppMusicRepeatMode repeatMode;

  AppMusicPlayerState copyWith({
    String? title,
    String? artist,
    Duration? position,
    Duration? duration,
    bool? playing,
    double? volume,
    bool? shuffle,
    AppMusicRepeatMode? repeatMode,
  }) {
    return AppMusicPlayerState(
      title: title ?? this.title,
      artist: artist ?? this.artist,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      playing: playing ?? this.playing,
      volume: volume ?? this.volume,
      shuffle: shuffle ?? this.shuffle,
      repeatMode: repeatMode ?? this.repeatMode,
    );
  }
}

class AppMusicPlayer extends StatelessWidget {
  const AppMusicPlayer({
    super.key,
    required this.state,
    required this.cover,
    required this.onPlayPause,
    required this.onPrevious,
    required this.onNext,
    required this.onSeek,
    required this.onVolumeChanged,
    required this.onShuffleChanged,
    required this.onRepeatModeChanged,
    this.onPlaylist,
  });

  final AppMusicPlayerState state;
  final Widget cover;
  final VoidCallback onPlayPause;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<double> onVolumeChanged;
  final ValueChanged<bool> onShuffleChanged;
  final ValueChanged<AppMusicRepeatMode> onRepeatModeChanged;
  final VoidCallback? onPlaylist;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      container: true,
      label: '音乐播放器：${state.title}，${state.artist}',
      child: Material(
        color: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final horizontal = constraints.maxWidth >= 680;
              final player = _MusicPlayerControls(
                state: state,
                onPlayPause: onPlayPause,
                onPrevious: onPrevious,
                onNext: onNext,
                onSeek: onSeek,
                onVolumeChanged: onVolumeChanged,
                onShuffleChanged: onShuffleChanged,
                onRepeatModeChanged: onRepeatModeChanged,
                onPlaylist: onPlaylist,
              );
              final artwork = ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(aspectRatio: 1, child: cover),
              );
              if (horizontal) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(width: 220, child: artwork),
                    const SizedBox(width: 24),
                    Expanded(child: player),
                  ],
                );
              }
              return Column(
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: artwork,
                  ),
                  const SizedBox(height: 18),
                  player,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MusicPlayerControls extends StatelessWidget {
  const _MusicPlayerControls({
    required this.state,
    required this.onPlayPause,
    required this.onPrevious,
    required this.onNext,
    required this.onSeek,
    required this.onVolumeChanged,
    required this.onShuffleChanged,
    required this.onRepeatModeChanged,
    required this.onPlaylist,
  });

  final AppMusicPlayerState state;
  final VoidCallback onPlayPause;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<double> onVolumeChanged;
  final ValueChanged<bool> onShuffleChanged;
  final ValueChanged<AppMusicRepeatMode> onRepeatModeChanged;
  final VoidCallback? onPlaylist;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final durationMs = state.duration.inMilliseconds;
    final positionMs = state.position.inMilliseconds.clamp(0, durationMs);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          state.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          state.artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 18),
        AppSlider(
          key: const ValueKey('app-music-seek'),
          value: durationMs <= 0 ? 0 : positionMs.toDouble(),
          max: durationMs <= 0 ? 1 : durationMs.toDouble(),
          semanticLabel: '播放进度',
          valueFormatter: (value) =>
              _formatDuration(Duration(milliseconds: value.round())),
          onChanged: durationMs <= 0
              ? null
              : (value) => onSeek(Duration(milliseconds: value.round())),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Text(_formatDuration(state.position)),
              const Spacer(),
              Text(_formatDuration(state.duration)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              key: const ValueKey('app-music-shuffle'),
              tooltip: '随机播放',
              isSelected: state.shuffle,
              onPressed: () => onShuffleChanged(!state.shuffle),
              icon: const Icon(Icons.shuffle_rounded),
              selectedIcon: const Icon(Icons.shuffle_on_rounded),
            ),
            IconButton(
              key: const ValueKey('app-music-previous'),
              tooltip: '上一首',
              iconSize: 30,
              onPressed: onPrevious,
              icon: const Icon(Icons.skip_previous_rounded),
            ),
            const SizedBox(width: 6),
            IconButton.filled(
              key: const ValueKey('app-music-play'),
              tooltip: state.playing ? '暂停' : '播放',
              iconSize: 36,
              onPressed: onPlayPause,
              icon: Icon(
                state.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              key: const ValueKey('app-music-next'),
              tooltip: '下一首',
              iconSize: 30,
              onPressed: onNext,
              icon: const Icon(Icons.skip_next_rounded),
            ),
            IconButton(
              key: const ValueKey('app-music-repeat'),
              tooltip: _repeatTooltip(state.repeatMode),
              isSelected: state.repeatMode != AppMusicRepeatMode.off,
              onPressed: () => onRepeatModeChanged(switch (state.repeatMode) {
                AppMusicRepeatMode.off => AppMusicRepeatMode.all,
                AppMusicRepeatMode.all => AppMusicRepeatMode.one,
                AppMusicRepeatMode.one => AppMusicRepeatMode.off,
              }),
              icon: Icon(
                state.repeatMode == AppMusicRepeatMode.one
                    ? Icons.repeat_one_rounded
                    : Icons.repeat_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Icon(Icons.volume_down_rounded),
            Expanded(
              child: AppSlider(
                key: const ValueKey('app-music-volume'),
                value: state.volume,
                semanticLabel: '音量',
                valueFormatter: (value) => '${(value * 100).round()}',
                onChanged: onVolumeChanged,
              ),
            ),
            const Icon(Icons.volume_up_rounded),
            if (onPlaylist != null) ...[
              const SizedBox(width: 8),
              IconButton(
                key: const ValueKey('app-music-playlist'),
                tooltip: '播放列表',
                onPressed: onPlaylist,
                icon: const Icon(Icons.queue_music_rounded),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

String _repeatTooltip(AppMusicRepeatMode mode) => switch (mode) {
  AppMusicRepeatMode.off => '循环关闭',
  AppMusicRepeatMode.all => '列表循环',
  AppMusicRepeatMode.one => '单曲循环',
};

String _formatDuration(Duration value) {
  final seconds = value.inSeconds.clamp(0, 359999);
  final minutes = seconds ~/ 60;
  final remainder = seconds % 60;
  return '$minutes:${remainder.toString().padLeft(2, '0')}';
}
