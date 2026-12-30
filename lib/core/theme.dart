import 'package:material_ui/material_ui.dart';

const _woodColor = Color(0xFFB4532A);

/// Marks what is right: in tune, on the beat, done.
const _okLight = Color(0xFF1F7A4D);
const _okDark = Color(0xFF7FD8A6);

ThemeData buildTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: _woodColor,
    tertiary: light ? _okLight : _okDark,
    onTertiary: light ? Colors.white : const Color(0xFF00391F),
    brightness: brightness,
  );
  return ThemeData(
    colorScheme: scheme,
    cardTheme: CardThemeData(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: scheme.surfaceContainer,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
  );
}
