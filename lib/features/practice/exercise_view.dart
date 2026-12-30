import 'package:guitar_practice/features/practice/diagrams.dart';
import 'package:guitar_practice/features/practice/exercise.dart';
import 'package:material_ui/material_ui.dart';

/// What to do in an exercise, with its diagrams.
class ExerciseView extends StatelessWidget {
  const new(this.exercise, {super.key});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(exercise.description),
      if (exercise.tab case final tab?) ...[
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Text(
            renderTab(tab),
            semanticsLabel: [for (final (string, fret) in tab) '$string弦$fret']
                .join('、'),
            style: const TextStyle(
              fontFamily: 'monospace',
              // iOS doesn't know the generic name.
              fontFamilyFallback: ['Menlo'],
              fontSize: 14,
              height: 1.3,
            ),
          ),
        ),
      ],
      if (exercise.scale case final scale?) ...[
        const SizedBox(height: 16),
        ScaleDiagram(scale),
      ],
      if (exercise.chords.isNotEmpty) ...[
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [for (final c in exercise.chords) ChordDiagram(c)],
        ),
      ],
    ],
  );
}
