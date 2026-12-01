import 'package:material_ui/material_ui.dart';

/// Brand seed color. The only place in the app with a hard-coded color.
const Color _seedColor = Color(0xFF2E7D32);

/// The one theme of the app. Screens read it with Theme.of(context).
ThemeData buildAppTheme() {
  final colorScheme = ColorScheme.fromSeed(seedColor: _seedColor);
  final base = ThemeData(colorScheme: colorScheme);
  final text = base.textTheme;

  // Minimum size for all buttons: full width, 52 px high (touch target >= 48).
  const buttonSize = Size.fromHeight(52);

  return base.copyWith(
    // Body and label text at least 16 (PRD accessibility rule).
    textTheme: text.copyWith(
      bodyLarge: text.bodyLarge?.copyWith(fontSize: 18),
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 16),
      bodySmall: text.bodySmall?.copyWith(fontSize: 16),
      labelLarge: text.labelLarge?.copyWith(fontSize: 16),
      labelMedium: text.labelMedium?.copyWith(fontSize: 16),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: buttonSize,
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        textStyle: text.titleMedium,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: text.bodyLarge,
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
    cardTheme: const CardThemeData(
      margin: EdgeInsets.symmetric(vertical: 6),
    ),
  );
}
