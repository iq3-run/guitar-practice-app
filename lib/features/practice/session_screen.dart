import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/core/clock.dart';
import 'package:guitar_practice/core/format.dart';
import 'package:guitar_practice/core/keep_screen_on.dart';
import 'package:guitar_practice/core/ui.dart';
import 'package:guitar_practice/features/metronome/metronome_controller.dart';
import 'package:guitar_practice/features/metronome/metronome_panel.dart';
import 'package:guitar_practice/features/practice/exercise_view.dart';
import 'package:guitar_practice/features/practice/practice_log.dart';
import 'package:guitar_practice/features/practice/practice_session.dart';
import 'package:material_ui/material_ui.dart';

enum _Leave { record, discard }

class SessionScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends ConsumerState<SessionScreen> {
  Future<void> _record() async {
    final messenger = ScaffoldMessenger.of(context);
    final now = ref.read(clockProvider)();
    final duration = ref.read(practiceSessionProvider.notifier).total;
    final saved = await saveWithFeedback(
      messenger,
      () => ref
          .read(practiceLogProvider.notifier)
          .add(
            PracticeEntry(
              id: now.millisecondsSinceEpoch,
              endedAt: now,
              duration: duration,
            ),
          ),
      message: '${formatMinutes(duration)}の練習を記録しました',
    );
    if (saved && mounted) _close();
  }

  void _close() {
    ref.read(metronomeProvider.notifier).stop();
    // Pop first: the screen has nothing to show without a session.
    Navigator.of(context).pop();
    ref.read(practiceSessionProvider.notifier).end();
  }

  Future<void> _leave() async {
    if (ref.read(practiceSessionProvider)?.isDone ?? true) {
      await _record();
      return;
    }
    final choice = await showDialog<_Leave>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('練習を終えますか？'),
        content: const Text('ここまでの練習時間を記録できます。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('続ける'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(_Leave.discard),
            child: const Text('記録しない'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_Leave.record),
            child: const Text('記録する'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case _Leave.record:
        await _record();
      case _Leave.discard:
        _close();
      case null:
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(practiceSessionProvider);
    return KeepScreenOn(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_leave());
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              session == null || session.isDone
                  ? '練習'
                  : '練習 ${session.index + 1} / ${session.items.length}',
            ),
            leading: IconButton(
              icon: const Icon(Icons.close),
              tooltip: '練習を終える',
              onPressed: _leave,
            ),
          ),
          body: session == null
              ? const SizedBox.shrink()
              : session.isDone
              ? _Done(practiced: session.practiced, onRecord: _record)
              : _Running(session: session),
        ),
      ),
    );
  }
}

class _Done extends StatelessWidget {
  const new({required this.practiced, required this.onRecord});

  final Duration practiced;
  final VoidCallback onRecord;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.check_circle,
          size: 72,
          color: Theme.of(context).colorScheme.tertiary,
        ),
        const SizedBox(height: 16),
        Text('おつかれさまでした', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text('練習した時間 ${formatMinutes(practiced)}'),
        const SizedBox(height: 24),
        FilledButton(onPressed: onRecord, child: const Text('記録して終える')),
      ],
    ),
  );
}

class _Running extends ConsumerWidget {
  const new({required this.session});

  final PracticeSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(practiceSessionProvider.notifier);
    final item = session.current;
    final next = session.index + 1 < session.items.length
        ? session.items[session.index + 1].title
        : null;
    final theme = Theme.of(context);
    return ContentList(
      children: [
        Text(item.title, style: theme.textTheme.headlineSmall),
        _Countdown(session: session),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FilledButton.tonalIcon(
              icon: Icon(session.isRunning ? Icons.pause : Icons.play_arrow),
              label: Text(session.isRunning ? '一時停止' : '再開'),
              onPressed: controller.togglePause,
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.skip_next),
              label: Text(next == null ? '終わりにする' : '次へ'),
              onPressed: controller.skip,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          next == null ? 'これが最後です' : '次は「$next」',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
        if (item.exercise case final exercise?)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ExerciseView(exercise),
            ),
          ),
        const SizedBox(height: 16),
        const MetronomePanel(),
        if (item.exercise?.bpm case final bpm?)
          Center(
            child: TextButton(
              onPressed: () =>
                  changeMetronome(context, ref, (s) => s.copyWith(bpm: bpm)),
              child: Text('この練習の目安 $bpm BPMに合わせる'),
            ),
          ),
      ],
    );
  }
}

class _Countdown extends ConsumerStatefulWidget {
  const new({required this.session});

  final PracticeSession session;

  @override
  ConsumerState<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends ConsumerState<_Countdown>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  String _shown = '';

  String get _text =>
      formatCountdown(widget.session.remaining(ref.read(clockProvider)()));

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) {
      if (_text != _shown) setState(() {});
    });
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(
    _shown = _text,
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.displayLarge
        ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
  );
}
