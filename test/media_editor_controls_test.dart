import 'package:flutter/material.dart';
import 'package:flutter_design/src/shared/widgets/app_image_viewer_editor.dart';
import 'package:flutter_design/src/shared/widgets/app_music_player.dart';
import 'package:flutter_design/src/shared/widgets/app_text_editor.dart';
import 'package:flutter_design/src/shared/widgets/app_video_player.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host(Widget child) => MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(child: SizedBox(width: 860, child: child)),
      ),
    ),
  );

  testWidgets('video player exposes playback, speed and picture controls', (
    tester,
  ) async {
    var state = const AppVideoPlayerState(
      position: Duration(seconds: 10),
      duration: Duration(minutes: 2),
      volume: .5,
    );

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => host(
          AppVideoPlayer(
            state: state,
            title: 'Test video',
            preview: const ColoredBox(color: Colors.indigo),
            onPlayPause: () =>
                setState(() => state = state.copyWith(playing: !state.playing)),
            onSeek: (value) =>
                setState(() => state = state.copyWith(position: value)),
            onVolumeChanged: (value) =>
                setState(() => state = state.copyWith(volume: value)),
            onMuteChanged: (value) =>
                setState(() => state = state.copyWith(muted: value)),
            onPlaybackSpeedChanged: (value) =>
                setState(() => state = state.copyWith(playbackSpeed: value)),
            onBrightnessChanged: (value) =>
                setState(() => state = state.copyWith(brightness: value)),
            onContrastChanged: (value) =>
                setState(() => state = state.copyWith(contrast: value)),
            onSaturationChanged: (value) =>
                setState(() => state = state.copyWith(saturation: value)),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('app-video-play')));
    await tester.pump();
    expect(state.playing, isTrue);

    await tester.tap(find.byKey(const ValueKey('app-video-speed')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1.5×'));
    await tester.pumpAndSettle();
    expect(state.playbackSpeed, 1.5);

    await tester.ensureVisible(
      find.byKey(const ValueKey('app-video-adjustments')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('app-video-adjustments')));
    await tester.pumpAndSettle();
    expect(find.text('亮度'), findsOneWidget);
    expect(find.text('对比度'), findsOneWidget);
    expect(find.text('饱和度'), findsOneWidget);
  });

  testWidgets('image editor rotates, crops and applies state', (tester) async {
    var state = const AppImageEditState();
    AppImageEditState? applied;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => host(
          AppImageViewerEditor(
            state: state,
            image: const ColoredBox(color: Colors.teal),
            onChanged: (value) => setState(() => state = value),
            onReset: () => setState(() => state = const AppImageEditState()),
            onApply: (value) => applied = value,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('app-image-rotate-right')));
    await tester.pump();
    expect(state.rotationQuarterTurns, 1);

    await tester.ensureVisible(find.text('1:1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1:1'));
    await tester.pump();
    expect(state.cropAspectRatio, 1);

    await tester.ensureVisible(find.byKey(const ValueKey('app-image-apply')));
    await tester.tap(find.byKey(const ValueKey('app-image-apply')));
    expect(applied?.rotationQuarterTurns, 1);
    expect(applied?.cropAspectRatio, 1);
  });

  testWidgets('text editor supports local undo, redo and save', (tester) async {
    String? saved;
    await tester.pumpWidget(
      host(
        AppTextEditor(initialText: 'alpha', onSave: (value) => saved = value),
      ),
    );

    final field = find.byKey(const ValueKey('app-text-editor-field'));
    await tester.enterText(field, 'alpha beta');
    await tester.pump();
    expect(find.textContaining('10 字符'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('app-text-editor-undo')));
    await tester.pump();
    expect(find.text('alpha'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('app-text-editor-redo')));
    await tester.pump();
    expect(find.text('alpha beta'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('app-text-editor-save')));
    expect(saved, 'alpha beta');
  });

  testWidgets('music player exposes transport, shuffle and repeat state', (
    tester,
  ) async {
    var state = const AppMusicPlayerState(
      title: 'Track',
      artist: 'Artist',
      position: Duration(seconds: 30),
      duration: Duration(minutes: 3),
      volume: .5,
    );

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => host(
          AppMusicPlayer(
            state: state,
            cover: const ColoredBox(color: Colors.deepPurple),
            onPlayPause: () =>
                setState(() => state = state.copyWith(playing: !state.playing)),
            onPrevious: () {},
            onNext: () {},
            onSeek: (value) =>
                setState(() => state = state.copyWith(position: value)),
            onVolumeChanged: (value) =>
                setState(() => state = state.copyWith(volume: value)),
            onShuffleChanged: (value) =>
                setState(() => state = state.copyWith(shuffle: value)),
            onRepeatModeChanged: (value) =>
                setState(() => state = state.copyWith(repeatMode: value)),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('app-music-play')));
    await tester.tap(find.byKey(const ValueKey('app-music-shuffle')));
    await tester.tap(find.byKey(const ValueKey('app-music-repeat')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('app-music-repeat')));
    await tester.pump();

    expect(state.playing, isTrue);
    expect(state.shuffle, isTrue);
    expect(state.repeatMode, AppMusicRepeatMode.one);
  });
}
