import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/features/tuner/microphone.dart';
import 'package:guitar_practice/features/tuner/pitch_stream.dart';

sealed class TunerState {
  const new();
}

class TunerStarting extends TunerState {
  const new();
}

class TunerDenied extends TunerState {
  const new();
}

class TunerFailed extends TunerState {
  const new();
}

class TunerListening extends TunerState {
  const new([this.hz]);

  /// Null while nothing is being played.
  final double? hz;
}

/// Listens while watched and the app is in the foreground.
final NotifierProvider<TunerController, TunerState> tunerProvider =
    NotifierProvider.autoDispose<TunerController, TunerState>(
      TunerController.new,
    );

class TunerController extends Notifier<TunerState> {
  // Cancelled in _stop.
  // ignore: cancel_subscriptions
  StreamSubscription<double?>? _subscription;

  /// Microphone calls run in order: a stop must not overtake its start.
  Future<void> _queue = Future.value();
  bool _wanted = false;

  @override
  TunerState build() {
    final microphone = ref.watch(microphoneProvider);
    // Not onInactive: the permission dialog itself causes that.
    final lifecycle = AppLifecycleListener(
      onHide: () => _setWanted(microphone, wanted: false),
      onShow: () => _setWanted(microphone, wanted: true),
    );
    ref.onDispose(() {
      lifecycle.dispose();
      _setWanted(microphone, wanted: false);
    });
    _setWanted(microphone, wanted: true);
    return const TunerStarting();
  }

  void retry() {
    final microphone = ref.read(microphoneProvider);
    state = const TunerStarting();
    _setWanted(microphone, wanted: false);
    _setWanted(microphone, wanted: true);
  }

  void _setWanted(Microphone microphone, {required bool wanted}) {
    _wanted = wanted;
    _queue = _queue.then((_) => _apply(microphone));
  }

  Future<void> _apply(Microphone microphone) async {
    try {
      if (!_wanted) {
        await _stop(microphone);
        return;
      }
      if (_subscription != null) return;
      if (!await microphone.requestPermission()) {
        _publish(const TunerDenied());
        return;
      }
      final audio = await microphone.start();
      _publish(const TunerListening());
      _subscription = pitches(audio, sampleRate: Microphone.sampleRate).listen(
        (hz) => _publish(TunerListening(hz)),
        onError: (Object e) {
          debugPrint('Tuner failed: $e');
          _publish(const TunerFailed());
        },
      );
    } on Object catch (e) {
      debugPrint('Tuner failed: $e');
      _publish(const TunerFailed());
    }
  }

  Future<void> _stop(Microphone microphone) async {
    final subscription = _subscription;
    _subscription = null;
    // Stopping ends the audio stream, which lets the cancel complete.
    final cancelled = subscription?.cancel();
    await microphone.stop();
    await cancelled;
  }

  void _publish(TunerState next) {
    if (ref.mounted && _wanted) state = next;
  }
}
