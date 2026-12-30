import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/core/audio/click_player.dart';
import 'package:guitar_practice/core/ui.dart';
import 'package:guitar_practice/core/value_stepper.dart';
import 'package:guitar_practice/features/metronome/metronome_controller.dart';
import 'package:guitar_practice/features/metronome/metronome_settings.dart';
import 'package:material_ui/material_ui.dart';

/// Tempo, beat lights and the start button.
class MetronomePanel extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final playing = state == MetronomeState.playing;
    final theme = Theme.of(context);
    return AsyncBody(
      value: ref.watch(metronomeSettingsProvider),
      builder: (settings) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ValueStepper(
            name: 'テンポ',
            value: settings.bpm,
            min: minBpm,
            max: maxBpm,
            onStep: (by) => changeMetronome(
              context,
              ref,
              (s) => s.copyWith(bpm: s.bpm + by),
            ),
            child: SizedBox(
              width: 150,
              child: Column(
                children: [
                  Text('${settings.bpm}', style: theme.textTheme.displayMedium),
                  const Text('BPM'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          BeatLights(settings: settings, playing: playing),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: Icon(playing ? Icons.stop : Icons.play_arrow),
            label: Text(playing ? 'メトロノームを止める' : 'メトロノームを鳴らす'),
            onPressed: ref.read(metronomeProvider.notifier).toggle,
          ),
          if (state == MetronomeState.failed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '音を鳴らせませんでした。もう一度お試しください。',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}

Future<bool> changeMetronome(
  BuildContext context,
  WidgetRef ref,
  MetronomeSettings Function(MetronomeSettings) update,
) => saveWithFeedback(
  ScaffoldMessenger.of(context),
  () => ref.read(metronomeSettingsProvider.notifier).change(update),
);

/// Follows the position of the sound itself, so light and click stay
/// together.
class BeatLights extends ConsumerStatefulWidget {
  const new({required this.settings, required this.playing, super.key});

  final MetronomeSettings settings;
  final bool playing;

  @override
  ConsumerState<BeatLights> createState() => _BeatLightsState();
}

class _BeatLightsState extends ConsumerState<BeatLights>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => _update());
  int? _beat;

  @override
  void initState() {
    super.initState();
    if (widget.playing) _ticker.start();
  }

  @override
  void didUpdateWidget(BeatLights oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing == _ticker.isActive) return;
    if (widget.playing) {
      _ticker.start();
    } else {
      _ticker.stop();
      _beat = null;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _update() {
    final position = ref.read(clickPlayerProvider).loopPosition;
    final beat = position == null
        ? null
        : position.inMicroseconds *
              widget.settings.bpm ~/
              Duration.microsecondsPerMinute %
              widget.settings.beatsPerBar;
    if (beat != _beat) setState(() => _beat = beat);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 10,
        children: [
          for (var i = 0; i < widget.settings.beatsPerBar; i++)
            Container(
              width: i == 0 ? 22 : 16,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == _beat
                    ? (i == 0 ? scheme.primary : scheme.tertiary)
                    : scheme.surfaceContainerHighest,
              ),
            ),
        ],
      ),
    );
  }
}
