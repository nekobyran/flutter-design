import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('public widgets honor Material 3 theme and reduced motion', (
    tester,
  ) async {
    final toastController = AppToastController();
    final islandController = AppDynamicIslandMessageController();
    addTearDown(toastController.dispose);
    addTearDown(islandController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.create(
          seedColor: Colors.blue,
          brightness: Brightness.light,
        ),
        darkTheme: AppTheme.create(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: AppToastHost(
              controller: toastController,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const AppPageHeader(title: 'Package consumer'),
                    AppDynamicIslandMessage(controller: islandController),
                    AppSeamlessCard(
                      child: const Text('Card'),
                      expandedBuilder: (_, dismiss) => const Text('Expanded'),
                    ),
                    AppImageViewerEditor(
                      state: const AppImageEditState(),
                      image: const SizedBox(width: 40, height: 40),
                      onChanged: (_) {},
                    ),
                    AppMusicPlayer(
                      state: const AppMusicPlayerState(
                        title: 'Track',
                        artist: 'Artist',
                        position: Duration.zero,
                        duration: Duration(minutes: 1),
                      ),
                      cover: const ColoredBox(color: Colors.black),
                      onPlayPause: () {},
                      onSeek: (_) {},
                      onVolumeChanged: (_) {},
                      onPrevious: () {},
                      onNext: () {},
                      onRepeatModeChanged: (_) {},
                      onShuffleChanged: (_) {},
                    ),
                    const AppTextEditor(initialText: 'hello'),
                    const AppContentPageSwitcher(
                      child: Text('Reduced motion content'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      Theme.of(tester.element(find.byType(Scaffold))).useMaterial3,
      isTrue,
    );
    expect(find.text('Package consumer'), findsOneWidget);
    expect(find.byType(AppDynamicIslandMessage), findsOneWidget);
    expect(find.byType(AppSeamlessCard), findsOneWidget);
    expect(find.byType(AppImageViewerEditor), findsOneWidget);
    expect(find.byType(AppMusicPlayer), findsOneWidget);
    expect(find.byType(AppTextEditor), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
