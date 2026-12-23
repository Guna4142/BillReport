import 'package:flutter/material.dart';

const ink = Color(0xFF0F172A);
const amber = Color(0xFFFFB020);
const sky = Color(0xFF38BDF8);
const paper = Color(0xFFF8FAFC);
const muted = Color(0xFF526075);
const line = Color(0xFFE2E8F0);
const danger = Color(0xFFB91C1C);
const dangerSoft = Color(0xFFFEE2E2);
const amberSoft = Color(0xFFFFF3D6);

ThemeData appTheme() {
  final button = FilledButton.styleFrom(
    backgroundColor: amber,
    foregroundColor: ink,
    minimumSize: const Size(64, 52),
    textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: amber)
        .copyWith(primary: ink, onPrimary: Colors.white, surface: Colors.white),
    scaffoldBackgroundColor: paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: ink,
      foregroundColor: Colors.white,
    ),
    filledButtonTheme: FilledButtonThemeData(style: button),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
  );
}
