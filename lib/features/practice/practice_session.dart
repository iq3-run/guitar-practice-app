import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/core/audio/click_player.dart';
import 'package:guitar_practice/core/clock.dart';
import 'package:guitar_practice/features/metronome/click_track.dart';
import 'package:guitar_practice/features/practice/menu_plan.dart';

/// A running practice. Time is derived from the clock, not from counting
/// ticks, so it stays right while the app is in the background.
@immutable
class PracticeSession {
  const new({
    required this.items,
    this.index = 0,
    this.elapsed = Duration.zero,
    this.practiced = Duration.zero,
    this.runningSince,
  });

  final List<MenuItem> items;

  /// Equal to the number of [items] once all are done.
  final int index;

  /// Time spent on the current item before [runningSince].
  final Duration elapsed;

  /// Time spent on earlier items.
  final Duration practiced;

  /// Null while paused.
  final DateTime? runningSince;

  bool get isDone => index >= items.length;
  bool get isRunning => runningSince != null;
  MenuItem get current => items[index];

  Duration _spent(DateTime now) {
    final since = runningSince;
    if (since == null || now.isBefore(since)) return elapsed;
    return elapsed + now.difference(since);
  }

  Duration remaining(DateTime now) => current.duration - _spent(now);

  Duration total(DateTime now) => isDone ? practiced : practiced + _spent(now);

  /// Moves past every item whose time is up at [now].
  PracticeSession advancedTo(DateTime now) {
    var session = this;
    while (session.isRunning && !session.isDone) {
      final left = session.remaining(now);
      if (left > Duration.zero) break;
      session = session._next(session.current.duration, now.add(left));
    }
    return session;
  }

  PracticeSession skipped(DateTime now) => _next(_spent(now), now);

  PracticeSession _next(Duration spent, DateTime at) {
    final last = index + 1 >= items.length;
    return PracticeSession(
      items: items,
      index: index + 1,
      practiced: practiced + spent,
      runningSince: isRunning && !last ? at : null,
    );
  }

  PracticeSession paused(DateTime now) => PracticeSession(
    items: items,
    index: index,
    elapsed: _spent(now),
    practiced: practiced,
  );

  PracticeSession resumed(DateTime now) => PracticeSession(
    items: items,
    index: index,
    elapsed: elapsed,
    practiced: practiced,
    runningSince: now,
  );
}

/// Null when not practicing.
final practiceSessionProvider =
    NotifierProvider<PracticeSessionController, PracticeSession?>(
      PracticeSessionController.new,
    );

class PracticeSessionController extends Notifier<PracticeSession?> {
  Timer? _timer;

  @override
  PracticeSession? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  DateTime get _now => ref.read(clockProvider)();

  void start(List<MenuItem> items) =>
      _set(PracticeSession(items: items, runningSince: _now));

  void togglePause() {
    final session = state?.advancedTo(_now);
    if (session == null || session.isDone) return;
    _set(session.isRunning ? session.paused(_now) : session.resumed(_now));
  }

  void skip() {
    final session = state?.advancedTo(_now);
    if (session != null && !session.isDone) _set(session.skipped(_now));
  }

  /// Time practiced so far.
  Duration get total {
    final now = _now;
    return state?.advancedTo(now).total(now) ?? Duration.zero;
  }

  void end() => _set(null);

  void _set(PracticeSession? session) {
    state = session;
    _timer?.cancel();
    if (session == null || !session.isRunning) return;
    _timer = Timer.periodic(const Duration(milliseconds: 200), (_) => _tick());
  }

  void _tick() {
    final before = state;
    final after = before?.advancedTo(_now);
    if (before == null || after == null || after.index == before.index) return;
    _set(after);
    unawaited(_chime());
  }

  Future<void> _chime() async {
    try {
      await ref.read(clickPlayerProvider).playOnce(renderChime());
    } on Object catch (e) {
      debugPrint('Playing the chime failed: $e');
    }
  }
}
