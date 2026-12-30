import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/core/audio/click_player.dart';
import 'package:guitar_practice/features/metronome/click_track.dart';
import 'package:guitar_practice/features/metronome/metronome_settings.dart';

enum MetronomeState { stopped, playing, failed }

final metronomeProvider = NotifierProvider<MetronomeController, MetronomeState>(
  MetronomeController.new,
);

/// Restarting for every step of a held +/- button would only stutter.
const _settleTime = Duration(milliseconds: 200);

class MetronomeController extends Notifier<MetronomeState> {
  bool _dirty = false;
  bool _syncing = false;
  Timer? _settle;

  @override
  MetronomeState build() {
    ref
      ..listen(metronomeSettingsProvider, (_, _) {
        if (state != MetronomeState.playing) return;
        _settle?.cancel();
        _settle = Timer(_settleTime, _requestSync);
      })
      ..onDispose(() => _settle?.cancel());
    return MetronomeState.stopped;
  }

  void start() => _set(MetronomeState.playing);

  void stop() => _set(MetronomeState.stopped);

  void toggle() => state == MetronomeState.playing ? stop() : start();

  void _set(MetronomeState next) {
    if (state == next) return;
    _settle?.cancel();
    state = next;
    _requestSync();
  }

  void _requestSync() {
    _dirty = true;
    if (!_syncing) unawaited(_sync());
  }

  /// Brings the player in line with [state], one step at a time, so quick
  /// taps can't leave it running after the last one said stop.
  Future<void> _sync() async {
    _syncing = true;
    final player = ref.read(clickPlayerProvider);
    try {
      while (_dirty && ref.mounted) {
        _dirty = false;
        if (state == MetronomeState.playing) {
          final settings = await ref.read(metronomeSettingsProvider.future);
          await player.loop(renderBar(settings));
        } else {
          await player.stopLoop();
        }
      }
    } on Object catch (e) {
      debugPrint('Metronome failed: $e');
      if (ref.mounted) state = MetronomeState.failed;
    } finally {
      _syncing = false;
    }
  }
}
