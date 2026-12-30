import 'dart:math';
import 'dart:typed_data';

import 'package:guitar_practice/core/audio/wav.dart';
import 'package:guitar_practice/features/metronome/metronome_settings.dart';

const clickSampleRate = 44100;

typedef _Click = ({double hz, double volume});

const _Click _accent = (hz: 1760, volume: 0.9);
const _Click _beat = (hz: 1175, volume: 0.7);
const _Click _sub = (hz: 880, volume: 0.3);
const _clickSeconds = 0.04;

int barFrames(MetronomeSettings s) =>
    (s.beatsPerBar * 60 * clickSampleRate / s.bpm).round();

/// Frame at which each click of the bar starts. Computed from the start of
/// the bar every time, so rounding errors don't add up.
List<int> clickFrames(MetronomeSettings s) {
  final count = s.beatsPerBar * s.subdivision;
  final frames = barFrames(s);
  return [for (var i = 0; i < count; i++) (i * frames / count).round()];
}

/// One bar of clicks, made to be looped. Looping rendered audio keeps the
/// tempo exact; timers would drift and jitter.
Uint8List renderBar(MetronomeSettings s) {
  final samples = Int16List(barFrames(s));
  for (final (i, start) in clickFrames(s).indexed) {
    final onBeat = i % s.subdivision == 0;
    _addClick(samples, start, switch (i) {
      0 when s.beatsPerBar > 1 => _accent,
      _ when onBeat => _beat,
      _ => _sub,
    });
  }
  return encodeWav(samples, sampleRate: clickSampleRate);
}

/// Two rising tones, for the end of an exercise.
Uint8List renderChime() {
  final samples = Int16List(clickSampleRate);
  _addClick(samples, 0, (hz: 880, volume: 0.6), seconds: 0.4);
  _addClick(samples, clickSampleRate ~/ 4, (
    hz: 1319,
    volume: 0.6,
  ), seconds: 0.7);
  return encodeWav(samples, sampleRate: clickSampleRate);
}

void _addClick(
  Int16List samples,
  int start,
  _Click click, {
  double seconds = _clickSeconds,
}) {
  final length = min(
    (seconds * clickSampleRate).round(),
    samples.length - start,
  );
  for (var i = 0; i < length; i++) {
    final t = i / clickSampleRate;
    final decay = exp(-5 * t / seconds);
    final value = sin(2 * pi * click.hz * t) * decay * click.volume * 32767;
    samples[start + i] = (samples[start + i] + value.round()).clamp(
      -32768,
      32767,
    );
  }
}
