import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guitar_practice/features/metronome/click_track.dart';
import 'package:guitar_practice/features/metronome/metronome_controller.dart';
import 'package:guitar_practice/features/metronome/metronome_settings.dart';
import 'package:guitar_practice/features/metronome/tap_tempo.dart';

import '../fakes.dart';

void main() {
  test('a bar has the exact length and evenly spaced clicks', () {
    const settings = MetronomeSettings(bpm: 97, beatsPerBar: 7, subdivision: 3);
    const exact = 60 * clickSampleRate / 97 / 3;
    for (final (i, frame) in clickFrames(settings).indexed) {
      expect(frame, closeTo(i * exact, 1));
    }
    final wav = renderBar(settings);
    final samples = (wav.length - 44) ~/ 2;
    expect(samples, (7 * 3 * exact).round());
    expect(ByteData.sublistView(wav).getUint32(40, Endian.little), samples * 2);
  });

  test('clicks do not overflow at the fastest setting', () {
    final wav = renderBar(
      const MetronomeSettings(bpm: maxBpm, subdivision: maxSubdivision),
    );
    final samples = Int16List.sublistView(wav, 44);
    expect(
      samples.reduce((a, b) => a > b ? a : b),
      inInclusiveRange(20000, 32000),
    );
  });

  test('tapping gives the tempo; a pause starts over', () {
    final taps = TapTempo();
    var now = DateTime(2026);
    expect(taps.tap(now), isNull);
    int? bpm;
    for (var i = 0; i < 4; i++) {
      now = now.add(const Duration(milliseconds: 500));
      bpm = taps.tap(now);
    }
    expect(bpm, 120);
    now = now.add(const Duration(seconds: 5));
    expect(taps.tap(now), isNull);
    now = now.add(const Duration(milliseconds: 750));
    expect(taps.tap(now), 80);
  });

  group('controller', () {
    late FakeClickPlayer clicks;
    late ProviderContainer container;

    setUp(() {
      installPreferences();
      clicks = FakeClickPlayer();
      container = ProviderContainer.test(
        overrides: testOverrides(clock: DateTime.now, clicks: clicks),
      );
    });

    test('a stop right after a start wins', () async {
      container.read(metronomeProvider.notifier)
        ..start()
        ..stop();
      await pumpEventQueue();
      expect(clicks.looping, isFalse);
      expect(container.read(metronomeProvider), MetronomeState.stopped);
    });

    test('many tempo steps restart the sound once', () async {
      container.read(metronomeProvider.notifier).start();
      await pumpEventQueue();
      expect(clicks.loops, hasLength(1));
      final settings = container.read(metronomeSettingsProvider.notifier);
      for (var i = 0; i < 5; i++) {
        await settings.change((s) => s.copyWith(bpm: s.bpm + 1));
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(clicks.loops, hasLength(2));
      expect(clicks.loops.last, renderBar(const MetronomeSettings(bpm: 85)));
    });

    test('a failing audio device is reported and can be retried', () async {
      clicks.fail = true;
      container.read(metronomeProvider.notifier).start();
      await pumpEventQueue();
      expect(container.read(metronomeProvider), MetronomeState.failed);
      clicks.fail = false;
      container.read(metronomeProvider.notifier).start();
      await pumpEventQueue();
      expect(clicks.looping, isTrue);
    });
  });
}
