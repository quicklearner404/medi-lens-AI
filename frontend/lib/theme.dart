import 'package:flutter/material.dart';

const _seed = Color(0xFF0F766E); // calm teal

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: _seed);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      centerTitle: false,
    ),
    cardTheme: const CardThemeData(margin: EdgeInsets.zero),
  );
}
