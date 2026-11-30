import 'package:flutter/material.dart';

ThemeData buildAppTheme() {
  const accent = Color(0xFFC2410C);
  final colors = ColorScheme.fromSeed(seedColor: accent)
      .copyWith(primary: accent, onPrimary: Colors.white);
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: const Color(0xFFF9F7F4),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFFF9F7F4),
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      filled: true,
      fillColor: Colors.white,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(48, 52)),
    ),
  );
}
