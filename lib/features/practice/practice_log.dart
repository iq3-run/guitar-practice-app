import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/core/clock.dart';
import 'package:guitar_practice/core/persisted_notifier.dart';

@immutable
class PracticeEntry {
  const new({required this.id, required this.endedAt, required this.duration});

  factory fromJson(Map<String, dynamic> json) => PracticeEntry(
    id: json['id'] as int,
    endedAt: decodeInstant(json['endedAt']),
    duration: Duration(seconds: json['seconds'] as int),
  );

  final int id;
  final DateTime endedAt;
  final Duration duration;

  Map<String, dynamic> toJson() => {
    'id': id,
    'endedAt': encodeInstant(endedAt),
    'seconds': duration.inSeconds,
  };
}

final practiceLogProvider =
    AsyncNotifierProvider<PracticeLogController, List<PracticeEntry>>(
      PracticeLogController.new,
    );

/// Every finished practice, newest first.
class PracticeLogController extends PersistedNotifier<List<PracticeEntry>> {
  @override
  String get storageKey => 'practice_log_v1';

  @override
  List<PracticeEntry> get initialValue => const [];

  @override
  List<PracticeEntry> decode(Object? json) => [
    for (final e in decodeObjectList(json)) PracticeEntry.fromJson(e),
  ];

  @override
  Object? encode(List<PracticeEntry> value) => [
    for (final e in value) e.toJson(),
  ];

  Future<void> add(PracticeEntry entry) => mutate(
    (log) => [...log, entry]..sort((a, b) => b.endedAt.compareTo(a.endedAt)),
  );

  Future<void> remove(int id) => mutate(
    (log) => [
      for (final e in log)
        if (e.id != id) e,
    ],
  );
}

@immutable
class PracticeStats {
  const new({
    required this.today,
    required this.lastSevenDays,
    required this.streakDays,
  });

  factory of(List<PracticeEntry> log, DateTime now) {
    var today = Duration.zero;
    var week = Duration.zero;
    final daysAgo = <int>{};
    for (final entry in log) {
      final ago = calendarDaysBetween(entry.endedAt, now);
      daysAgo.add(ago);
      if (ago == 0) today += entry.duration;
      if (ago >= 0 && ago < 7) week += entry.duration;
    }
    // Not having practiced yet today doesn't break the streak.
    final first = daysAgo.contains(0) ? 0 : 1;
    var streak = 0;
    while (daysAgo.contains(first + streak)) {
      streak++;
    }
    return PracticeStats(today: today, lastSevenDays: week, streakDays: streak);
  }

  final Duration today;
  final Duration lastSevenDays;
  final int streakDays;
}
