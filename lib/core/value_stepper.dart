import 'package:guitar_practice/core/repeating_icon_button.dart';
import 'package:material_ui/material_ui.dart';

/// A number between - and + buttons, which repeat while held.
class ValueStepper extends StatelessWidget {
  const new({
    required this.name,
    required this.value,
    required this.min,
    required this.max,
    required this.onStep,
    required this.child,
    this.step = 1,
    super.key,
  });

  /// What the number is, for screen readers.
  final String name;
  final int value;
  final int min;
  final int max;
  final int step;

  /// Called with the change, so that quick steps add up.
  final ValueChanged<int> onStep;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      RepeatingIconButton(
        icon: Icons.remove,
        label: '$nameを下げる',
        onPressed: value <= min ? null : () => onStep(-step),
      ),
      Flexible(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: child,
        ),
      ),
      RepeatingIconButton(
        icon: Icons.add,
        label: '$nameを上げる',
        onPressed: value >= max ? null : () => onStep(step),
      ),
    ],
  );
}
