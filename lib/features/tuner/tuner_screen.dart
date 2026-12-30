import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/core/keep_screen_on.dart';
import 'package:guitar_practice/core/ui.dart';
import 'package:guitar_practice/core/value_stepper.dart';
import 'package:guitar_practice/features/tuner/tuner_controller.dart';
import 'package:guitar_practice/features/tuner/tuner_settings.dart';
import 'package:guitar_practice/features/tuner/tuning.dart';
import 'package:material_ui/material_ui.dart';

/// Cents shown to either side of the middle.
const _gaugeRange = 50.0;

class TunerScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('チューナー')),
    body: AsyncBody(
      value: ref.watch(tunerSettingsProvider),
      builder: (settings) => ContentList(
        children: [
          KeepScreenOn(child: _Display(settings: settings)),
          const SectionTitle('チューニング'),
          Wrap(
            spacing: 8,
            children: [
              for (final tuning in Tuning.values)
                ChoiceChip(
                  label: Text(tuning.label),
                  selected: tuning == settings.tuning,
                  onSelected: (_) =>
                      _change(context, ref, (s) => s.copyWith(tuning: tuning)),
                ),
            ],
          ),
          const SectionTitle('基準の高さ（A4）'),
          ValueStepper(
            name: '基準の高さ',
            value: settings.a4,
            min: minA4,
            max: maxA4,
            onStep: (by) =>
                _change(context, ref, (s) => s.copyWith(a4: s.a4 + by)),
            child: Text(
              '${settings.a4} Hz',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ],
      ),
    ),
  );

  Future<bool> _change(
    BuildContext context,
    WidgetRef ref,
    TunerSettings Function(TunerSettings) update,
  ) => saveWithFeedback(
    ScaffoldMessenger.of(context),
    () => ref.read(tunerSettingsProvider.notifier).change(update),
  );
}

class _Display extends ConsumerWidget {
  const new({required this.settings});

  final TunerSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tunerProvider);
    final hz = state is TunerListening ? state.hz : null;
    final reading = hz == null
        ? null
        : TunerReading.of(hz, settings.tuning, a4: settings.a4);
    final theme = Theme.of(context);
    final color = reading == null
        ? theme.colorScheme.outline
        : reading.inTune
        ? theme.colorScheme.tertiary
        : theme.colorScheme.primary;
    return Column(
      children: [
        const SizedBox(height: 8),
        Text(
          reading == null
              ? '–'
              : pitchClassName(settings.tuning.strings[reading.stringIndex]),
          style: theme.textTheme.displayLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(
          height: 64,
          width: double.infinity,
          child: CustomPaint(
            painter: _GaugePainter(
              cents: reading?.cents,
              needle: color,
              scheme: theme.colorScheme,
            ),
          ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          // Tall enough for the error, so nothing below jumps.
          constraints: const BoxConstraints(minHeight: 120),
          child: Center(child: _message(ref, state, reading, theme)),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final (i, midi) in settings.tuning.strings.indexed)
              _StringLabel(
                number: 6 - i,
                note: noteName(midi),
                color: reading?.stringIndex == i ? color : null,
              ),
          ],
        ),
      ],
    );
  }

  Widget _message(
    WidgetRef ref,
    TunerState state,
    TunerReading? reading,
    ThemeData theme,
  ) {
    final style = theme.textTheme.titleMedium;
    switch (state) {
      case TunerStarting():
        return Text('マイクを準備しています…', style: style);
      case TunerDenied() || TunerFailed():
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              state is TunerDenied
                  ? 'マイクを使えません。\n端末の設定で、このアプリにマイクを許可してください。'
                  : 'マイクの音を読み取れませんでした。',
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: ref.read(tunerProvider.notifier).retry,
              child: const Text('もう一度試す'),
            ),
          ],
        );
      case TunerListening():
        if (reading == null) return Text('弦を1本ずつ弾いてください', style: style);
        final cents = reading.cents.round();
        return Text(
          reading.inTune
              ? '合っています'
              : cents < 0
              ? '${-cents}セント低い ― 弦を締める'
              : '$centsセント高い ― 弦を緩める',
          style: style,
        );
    }
  }
}

class _StringLabel extends StatelessWidget {
  const new({required this.number, required this.note, required this.color});

  final int number;
  final String note;

  /// Set when this is the string being played.
  final Color? color;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('$number弦', style: Theme.of(context).textTheme.bodySmall),
      Text(
        note,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: color,
          fontWeight: color == null ? null : FontWeight.bold,
        ),
      ),
    ],
  );
}

class _GaugePainter extends CustomPainter {
  const new({required this.cents, required this.needle, required this.scheme});

  final double? cents;
  final Color needle;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    double x(double cents) =>
        size.width / 2 + cents / _gaugeRange * (size.width / 2 - 12);
    final middle = size.height / 2;
    canvas.drawRRect(
      RRect.fromLTRBR(
        x(-inTuneCents.toDouble()),
        4,
        x(inTuneCents.toDouble()),
        size.height - 4,
        const Radius.circular(6),
      ),
      Paint()..color = scheme.tertiary.withValues(alpha: 0.2),
    );
    final tick = Paint()
      ..color = scheme.outline
      ..strokeWidth = 1.5;
    for (var c = -_gaugeRange; c <= _gaugeRange; c += 10) {
      final half = c == 0 ? 20.0 : 9.0;
      canvas.drawLine(
        Offset(x(c), middle - half),
        Offset(x(c), middle + half),
        tick,
      );
    }
    final value = cents;
    if (value == null) return;
    final at = x(value.clamp(-_gaugeRange, _gaugeRange));
    canvas.drawLine(
      Offset(at, 4),
      Offset(at, size.height - 4),
      Paint()
        ..color = needle
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.cents != cents || old.needle != needle || old.scheme != scheme;
}
