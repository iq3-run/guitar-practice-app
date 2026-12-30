import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/core/clock.dart';
import 'package:guitar_practice/core/format.dart';
import 'package:guitar_practice/core/ui.dart';
import 'package:guitar_practice/features/practice/exercise.dart';
import 'package:guitar_practice/features/practice/exercise_view.dart';
import 'package:guitar_practice/features/practice/exercises.dart';
import 'package:guitar_practice/features/practice/menu_plan.dart';
import 'package:guitar_practice/features/practice/practice_log.dart';
import 'package:guitar_practice/features/practice/practice_session.dart';
import 'package:guitar_practice/features/practice/practice_settings.dart';
import 'package:guitar_practice/features/practice/session_screen.dart';
import 'package:material_ui/material_ui.dart';

const _singleExercise = Duration(minutes: 5);

class PracticeScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> {
  /// How often the user asked for another menu.
  int _reshuffles = 0;

  Future<void> _start(List<MenuItem> items) async {
    ref.read(practiceSessionProvider.notifier).start(items);
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SessionScreen()));
  }

  Future<void> _change(PracticeSettings Function(PracticeSettings) update) =>
      saveWithFeedback(
        ScaffoldMessenger.of(context),
        () => ref.read(practiceSettingsProvider.notifier).change(update),
      );

  void _showExercise(Exercise exercise) => showFormSheet(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(exercise.title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        ExerciseView(exercise),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop();
            unawaited(_start([MenuItem(exercise, _singleExercise)]));
          },
          child: Text('これだけ${formatMinutes(_singleExercise)}練習する'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(nowProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('練習')),
      body: AsyncBody(
        value: ref.watch(practiceSettingsProvider),
        builder: (settings) {
          final menu = planMenu(
            exercises: exercises,
            minutes: settings.minutes,
            level: settings.level,
            variation: calendarDaysBetween(DateTime(2026), now) + _reshuffles,
          );
          return ContentList(
            children: [
              _StatsCard(now: now),
              Row(
                children: [
                  const Expanded(child: SectionTitle('今日のメニュー')),
                  TextButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('別の案'),
                    onPressed: () => setState(() => _reshuffles++),
                  ),
                ],
              ),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  for (final m in practiceMinuteChoices)
                    ButtonSegment(value: m, label: Text('$m分')),
                ],
                selected: {settings.minutes},
                onSelectionChanged: (s) =>
                    _change((p) => p.copyWith(minutes: s.single)),
              ),
              const SizedBox(height: 8),
              SegmentedButton<Level>(
                showSelectedIcon: false,
                segments: [
                  for (final l in Level.values)
                    ButtonSegment(value: l, label: Text(l.label)),
                ],
                selected: {settings.level},
                onSelectionChanged: (s) =>
                    _change((p) => p.copyWith(level: s.single)),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    for (final item in menu)
                      _ExerciseTile(
                        exercise: item.exercise!,
                        trailing: formatMinutes(item.duration),
                        onTap: _showExercise,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: const Text('このメニューで始める'),
                onPressed: () => _start(menu),
              ),
              TextButton(
                onPressed: () => _start([
                  MenuItem(null, Duration(minutes: settings.minutes)),
                ]),
                child: Text('メニューを使わず${settings.minutes}分はかる'),
              ),
              const SectionTitle('練習の一覧'),
              for (final category in ExerciseCategory.values)
                ExpansionTile(
                  title: Text(category.label),
                  shape: const Border(),
                  children: [
                    for (final e in exercises)
                      if (e.category == category)
                        _ExerciseTile(
                          exercise: e,
                          trailing: e.level.label,
                          onTap: _showExercise,
                        ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  const new({
    required this.exercise,
    required this.trailing,
    required this.onTap,
  });

  final Exercise exercise;
  final String trailing;
  final ValueChanged<Exercise> onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(exercise.title),
    subtitle: Text(
      [
        exercise.category.label,
        if (exercise.bpm case final bpm?) '$bpm BPMから',
      ].join('・'),
    ),
    trailing: Text(trailing),
    onTap: () => onTap(exercise),
  );
}

class _StatsCard extends ConsumerWidget {
  const new({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final log = ref.watch(practiceLogProvider);
    return Card(
      child: InkWell(
        onTap: () => showFormSheet(context, const _History()),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 52,
            child: AsyncBody(
              value: log,
              builder: (log) {
                final stats = PracticeStats.of(log, now);
                return Row(
                  children: [
                    _Stat('今日', formatMinutes(stats.today)),
                    _Stat('7日間', formatMinutes(stats.lastSevenDays)),
                    _Stat('連続', '${stats.streakDays}日'),
                    const Icon(Icons.history, semanticLabel: '練習の記録を見る'),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const new(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.only(right: 12),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            Text(value, style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
      ),
    ),
  );
}

class _History extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) => AsyncBody(
    value: ref.watch(practiceLogProvider),
    builder: (log) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('練習の記録', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (log.isEmpty) const Text('まだ記録がありません。'),
        for (final entry in log.take(60))
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(formatMinutes(entry.duration)),
            subtitle: Text(formatDate(entry.endedAt)),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: '記録を消す',
              onPressed: () {
                final log = ref.read(practiceLogProvider.notifier);
                unawaited(
                  saveWithFeedback(
                    ScaffoldMessenger.of(context),
                    () => log.remove(entry.id),
                    message: '記録を消しました',
                    undo: () => log.add(entry),
                  ),
                );
              },
            ),
          ),
      ],
    ),
  );
}
