import 'package:flutter/material.dart';

/// Tokens taken from the founder's mobile prototype.
class PColors {
  static const purple = Color(0xFF7451B7);
  static const deep = Color(0xFF342449);
  static const navy = Color(0xFF2A1F63); // app-store logo background
  static const light = Color(0xFFF5F0FF);
  static const bg = Color(0xFFF7F4FB);
  static const border = Color(0xFFECE7F2);
  static const ink = Color(0xFF2B2835);
  static const muted = Color(0xFF756F83);
  static const green = Color(0xFF248A67);
  static const mint = Color(0xFFDAF7EB);
  static const red = Color(0xFFCC5965);
  static const redLight = Color(0xFFFBE7E9);
  static const grey = Color(0xFF82909A);
  static const greyLight = Color(0xFFEDEFF1);
  static const highlight = Color(0xFFEBDFFF);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: PColors.purple,
    primary: PColors.purple,
    surface: Colors.white,
    onSurface: PColors.ink,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, scaffoldBackgroundColor: PColors.bg);
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: PColors.ink, displayColor: PColors.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: PColors.bg,
      foregroundColor: PColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: PColors.ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: PColors.purple,
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: PColors.purple,
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        side: const BorderSide(color: PColors.border, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: PColors.border),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: PColors.light,
      labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    ),
    checkboxTheme: CheckboxThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))),
  );
}
