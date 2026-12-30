import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guitar_practice/app.dart';
import 'package:guitar_practice/features/songs/songs_controller.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

void main() {
  late DateTime now;
  late FakeClickPlayer clicks;
  late FakeMicrophone microphone;
  late FakeSongPlayer song;

  setUp(() {
    now = DateTime(2026, 7, 10, 12);
    clicks = FakeClickPlayer();
    microphone = FakeMicrophone();
    song = FakeSongPlayer();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          ...testOverrides(
            clock: () => now,
            clicks: clicks,
            microphone: microphone,
            song: song,
          ),
          songFolderProvider.overrideWith((ref) async => Directory('songs')),
        ],
        child: const GuitarPracticeApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> hideAndShow(WidgetTester tester, VoidCallback hidden) async {
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pump();
    hidden();
    [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pump();
  }

  /// The countdown never settles.
  Future<void> pumpRoute(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('a practice runs through the menu and is recorded', (
    tester,
  ) async {
    installPreferences();
    await pumpApp(tester);
    await tester.tap(find.text('15分'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('このメニューで始める'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('このメニューで始める'));
    await pumpRoute(tester);
    expect(find.text('練習 1 / 4'), findsOneWidget);

    now = now.add(const Duration(minutes: 4));
    await pumpRoute(tester);
    expect(find.text('練習 2 / 4'), findsOneWidget);
    expect(clicks.chimes, 1);

    now = now.add(const Duration(hours: 1));
    await pumpRoute(tester);
    expect(find.text('おつかれさまでした'), findsOneWidget);
    await tester.tap(find.text('記録して終える'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(find.text('1日'), findsOneWidget);
    expect(find.text('15分'), findsNWidgets(3));
  });

  testWidgets('a practice stays open when recording fails', (tester) async {
    final preferences = installPreferences();
    await pumpApp(tester);
    await tester.scrollUntilVisible(
      find.text('メニューを使わず30分はかる'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('メニューを使わず30分はかる'));
    await pumpRoute(tester);
    now = now.add(const Duration(minutes: 5));
    preferences.failWrites = true;
    await tester.tap(find.byTooltip('練習を終える'));
    await pumpRoute(tester);
    await tester.tap(find.text('記録する'));
    await pumpRoute(tester);
    expect(find.text('保存できませんでした'), findsOneWidget);
    expect(find.text('自由練習'), findsOneWidget);

    preferences.failWrites = false;
    await tester.tap(find.byTooltip('練習を終える'));
    await pumpRoute(tester);
    await tester.tap(find.text('記録する'));
    await tester.pumpAndSettle();
    expect(find.text('5分の練習を記録しました'), findsOneWidget);
  });

  testWidgets('the microphone is only on while the tuner is visible', (
    tester,
  ) async {
    installPreferences();
    await pumpApp(tester);
    await tester.tap(find.text('メトロノーム'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('メトロノームを鳴らす'));
    await pumpRoute(tester);
    expect(clicks.looping, isTrue);
    expect(microphone.isOn, isFalse);

    await tester.tap(find.text('チューナー'));
    await pumpRoute(tester);
    expect(clicks.looping, isFalse);
    expect(microphone.isOn, isTrue);
    expect(find.text('弦を1本ずつ弾いてください'), findsOneWidget);

    await hideAndShow(tester, () => expect(microphone.isOn, isFalse));
    expect(microphone.isOn, isTrue);

    await tester.tap(find.text('曲'));
    await pumpRoute(tester);
    expect(microphone.isOn, isFalse);
  });

  testWidgets('the tuner recovers once the microphone is allowed', (
    tester,
  ) async {
    installPreferences();
    microphone.allowed = false;
    await pumpApp(tester);
    await tester.tap(find.text('チューナー'));
    await tester.pumpAndSettle();
    expect(find.textContaining('マイクを使えません'), findsOneWidget);
    microphone.allowed = true;
    await tester.tap(find.text('もう一度試す'));
    await tester.pumpAndSettle();
    expect(find.text('弦を1本ずつ弾いてください'), findsOneWidget);
  });

  testWidgets('a song keeps its speed and repeats its section', (tester) async {
    installPreferences({
      'songs_v1': jsonEncode([
        {'id': 1, 'title': '練習曲', 'fileName': '1.mp3', 'speedPercent': 80},
      ]),
    });
    await pumpApp(tester);
    await tester.tap(find.text('曲'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('練習曲'));
    await tester.pumpAndSettle();
    expect(song.speed, 0.8);

    await tester.tap(find.text('70%'));
    await tester.pumpAndSettle();
    expect(song.speed, 0.7);

    await tester.tap(find.byTooltip('再生'));
    Future<void> playTo(int seconds) async {
      song.position.add(Duration(seconds: seconds));
      await tester.pumpAndSettle();
    }

    await playTo(10);
    await tester.scrollUntilVisible(
      find.text('ここまで'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('ここから'));
    await tester.pumpAndSettle();
    await playTo(20);
    await tester.tap(find.text('ここまで'));
    await tester.pumpAndSettle();
    await playTo(15);
    song.seeks.clear();
    await playTo(20);
    expect(song.seeks, [const Duration(seconds: 10)]);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(song.disposed, isTrue);
    expect(find.text('70%・区間リピート'), findsOneWidget);
  });
  testWidgets('a fast song jumps back right at the end of its section', (
    tester,
  ) async {
    installPreferences({
      'songs_v1': jsonEncode([
        {
          'id': 1,
          'title': '練習曲',
          'fileName': '1.mp3',
          'speedPercent': 200,
          'loopStart': 10000,
          'loopEnd': 10500,
        },
      ]),
    });
    await pumpApp(tester);
    await tester.tap(find.text('曲'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('練習曲'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('再生'));
    await tester.pump();
    song.seeks.clear();

    // 100 ms of music are left, which take 50 ms.
    Future<void> nearEnd() async {
      song.position.add(const Duration(milliseconds: 10400));
      await tester.pump();
    }

    await nearEnd();
    await tester.pump(const Duration(milliseconds: 45));
    expect(song.seeks, isEmpty);
    await tester.pump(const Duration(milliseconds: 10));
    expect(song.seeks, [const Duration(seconds: 10)]);

    song.seeks.clear();
    await nearEnd();
    await tester.tap(find.byTooltip('一時停止'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(song.seeks, isEmpty);
  });
}
