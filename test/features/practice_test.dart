import 'package:flutter_test/flutter_test.dart';
import 'package:guitar_practice/core/format.dart';
import 'package:guitar_practice/features/practice/exercise.dart';
import 'package:guitar_practice/features/practice/exercises.dart';
import 'package:guitar_practice/features/practice/menu_plan.dart';
import 'package:guitar_practice/features/practice/practice_log.dart';
import 'package:guitar_practice/features/practice/practice_session.dart';
import 'package:guitar_practice/features/practice/practice_settings.dart';

void main() {
  group('exercises', () {
    test('have unique ids and playable content', () {
      expect({for (final e in exercises) e.id}, hasLength(exercises.length));
      for (final e in exercises) {
        for (final (string, fret) in e.tab ?? const <TabNote>[]) {
          expect(string, inInclusiveRange(1, 6), reason: e.id);
          expect(fret, inInclusiveRange(0, 15), reason: e.id);
        }
      }
    });

    test('chord shapes contain only and all notes of their chord', () {
      const chords = {
        'C': {0, 4, 7},
        'G': {7, 11, 2},
        'D': {2, 6, 9},
        'A': {9, 1, 4},
        'E': {4, 8, 11},
        'Em': {4, 7, 11},
        'Am': {9, 0, 4},
        'F': {5, 9, 0},
        'Bm': {11, 2, 6},
        'Dm7': {2, 5, 9, 0},
        'G7': {7, 11, 2, 5},
        'Cmaj7': {0, 4, 7, 11},
      };
      for (final chord in {for (final e in exercises) ...e.chords}) {
        expect(
          {
            for (final (i, fret) in chord.frets.indexed)
              if (fret != null) (openStrings[i] + fret) % 12,
          },
          chords[chord.name],
          reason: chord.name,
        );
      }
    });

    test('the A minor pentatonic is the well-known box', () {
      final scale = exercises.firstWhere((e) => e.id == 'a_minor_penta').scale!;
      expect(
        [for (var i = 0; i < 6; i++) scaleFrets(scale, i)],
        [
          [5, 8],
          [5, 7],
          [5, 7],
          [5, 7],
          [5, 8],
          [5, 8],
        ],
      );
    });

    test('a tab lines up with frets of two digits', () {
      final lines = renderTab([(6, 9), (1, 12)]).split('\n');
      expect(lines.first, 'e|---12-|');
      expect(lines.last, 'E|-9----|');
    });
  });

  group('menu', () {
    List<MenuItem> plan(int minutes, Level level, int variation) => planMenu(
      exercises: exercises,
      minutes: minutes,
      level: level,
      variation: variation,
    );

    test('fills the time exactly, from every category, without repeats', () {
      for (final minutes in practiceMinuteChoices) {
        for (final level in Level.values) {
          for (var day = 0; day < 12; day++) {
            final menu = plan(minutes, level, day);
            final chosen = [for (final i in menu) i.exercise!];
            expect(
              menu.fold(Duration.zero, (sum, i) => sum + i.duration),
              Duration(minutes: minutes),
            );
            expect(menu.every((i) => i.duration > Duration.zero), isTrue);
            expect(chosen.toSet(), hasLength(chosen.length));
            expect({
              for (final e in chosen) e.category,
            }, ExerciseCategory.values.toSet());
            expect(chosen.every((e) => e.level.index <= level.index), isTrue);
          }
        }
      }
    });

    test('changes from day to day and gets to every fitting exercise', () {
      for (final level in Level.values) {
        final seen = <Exercise>{};
        for (var day = 0; day < 24; day++) {
          final today = [for (final i in plan(15, level, day)) i.exercise];
          expect(
            today,
            isNot([for (final i in plan(15, level, day + 1)) i.exercise]),
          );
          seen.addAll(today.nonNulls);
        }
        expect(seen, {
          for (final e in exercises)
            if (e.level.index <= level.index) e,
        }, reason: level.name);
      }
    });
  });

  group('session', () {
    final start = DateTime(2026, 7, 10, 12);
    DateTime at(int seconds) => start.add(Duration(seconds: seconds));
    const items = [
      MenuItem(null, Duration(minutes: 1)),
      MenuItem(null, Duration(minutes: 2)),
    ];
    final session = PracticeSession(items: items, runningSince: start);

    test('catches up after a long time in the background', () {
      final second = session.advancedTo(at(90));
      expect(second.index, 1);
      expect(second.remaining(at(90)), const Duration(seconds: 90));
      final done = session.advancedTo(at(100000));
      expect(done.isDone, isTrue);
      expect(done.total(at(100000)), const Duration(minutes: 3));
    });

    test('pauses do not count', () {
      final resumed = session.paused(at(20)).resumed(at(500));
      expect(resumed.remaining(at(510)), const Duration(seconds: 30));
      expect(resumed.total(at(510)), const Duration(seconds: 30));
    });

    test('skipping counts only the time spent, and stays paused', () {
      final skipped = session.paused(at(20)).skipped(at(30));
      expect(skipped.index, 1);
      expect(skipped.isRunning, isFalse);
      expect(skipped.total(at(99)), const Duration(seconds: 20));
    });
  });

  test('stats: today, seven days and streak', () {
    final now = DateTime(2026, 7, 10, 9);
    PracticeEntry entry(int daysAgo) => PracticeEntry(
      id: daysAgo,
      endedAt: DateTime(2026, 7, 10 - daysAgo, 22),
      duration: const Duration(minutes: 20),
    );
    // Nothing today yet: the streak up to yesterday still stands.
    final stats = PracticeStats.of([
      for (final d in [1, 2, 4, 6, 7]) entry(d),
    ], now);
    expect(stats.today, Duration.zero);
    expect(stats.lastSevenDays, const Duration(minutes: 80));
    expect(stats.streakDays, 2);
    expect(PracticeStats.of([entry(0), entry(1)], now).streakDays, 2);
    expect(PracticeStats.of([entry(2)], now).streakDays, 0);
  });

  test('formats', () {
    expect(formatMinutes(const Duration(seconds: 30)), '1分未満');
    expect(formatMinutes(const Duration(minutes: 65)), '1時間5分');
    expect(formatClock(const Duration(seconds: 185)), '3:05');
    expect(formatCountdown(const Duration(milliseconds: 100)), '0:01');
  });
}
