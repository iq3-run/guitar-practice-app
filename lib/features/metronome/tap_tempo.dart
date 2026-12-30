import 'package:guitar_practice/features/metronome/metronome_settings.dart';

/// Works out a tempo from taps on a button.
class TapTempo {
  static const _maxTaps = 6;
  static const _pause = Duration(seconds: 2);

  final List<DateTime> _taps = [];

  /// The tempo so far; null until there are two taps. A long pause starts
  /// over.
  int? tap(DateTime now) {
    if (_taps.isNotEmpty && now.difference(_taps.last) > _pause) _taps.clear();
    _taps.add(now);
    if (_taps.length > _maxTaps) _taps.removeAt(0);
    final elapsed = now.difference(_taps.first).inMicroseconds;
    if (elapsed <= 0) return null;
    final bpm = (_taps.length - 1) * Duration.microsecondsPerMinute / elapsed;
    return bpm.round().clamp(minBpm, maxBpm);
  }
}
