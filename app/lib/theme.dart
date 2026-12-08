import 'package:flutter/material.dart';

import 'widgets.dart' show FadeSlideTransitions;

/// Colours sampled from the reference design (توثيق/صور/2026-12-07-تصميم-مرجعي.jpg).
class C {
  static const bgTop = Color(0xFF0E211B);
  static const bg = Color(0xFF17332B);
  static const card = Color(0xFF22413A);
  static const cardHi = Color(0xFF2B5045);
  static const gold = Color(0xFFE3B47C);
  static const goldDeep = Color(0xFFC99556);
  static const cream = Color(0xFFF3E9D8);
  static const ink = Color(0xFF1B2A24); // text on cream / gold
  static const text = Color(0xFFF5EEDF);
  static const muted = Color(0xFFAFBDB4);
}

ThemeData buildTheme() {
  const ui = 'Tajawal';
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: ui,
    scaffoldBackgroundColor: C.bg,
    colorScheme: const ColorScheme.dark(
      primary: C.gold,
      onPrimary: C.ink,
      secondary: C.gold,
      surface: C.bg,
      onSurface: C.text,
    ),
  );
  return base.copyWith(
    pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: FadeSlideTransitions()}),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      foregroundColor: C.text,
      titleTextStyle: TextStyle(fontFamily: 'Amiri', fontSize: 22, fontWeight: FontWeight.bold, color: C.text),
    ),
    cardTheme: CardThemeData(
      color: C.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: C.gold.withValues(alpha: .15))),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.gold,
        foregroundColor: C.ink,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        textStyle: const TextStyle(fontFamily: ui, fontSize: 17, fontWeight: FontWeight.bold),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: C.bgTop,
      indicatorColor: C.gold.withValues(alpha: .18),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(fontFamily: ui, fontSize: 12, color: s.contains(WidgetState.selected) ? C.gold : C.muted),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? C.gold : C.muted),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.card,
      hintStyle: const TextStyle(color: C.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.ink : C.muted),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.gold : C.card),
    ),
  );
}
