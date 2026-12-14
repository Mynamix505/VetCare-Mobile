import 'package:flutter/material.dart';

/// Палітра релізу 2.0 (світла і темна теми). Кольори задаються не константами у віджетах,
/// а через ThemeExtension – тому кожен екран автоматично перемальовується при зміні теми.
@immutable
class VetPalette extends ThemeExtension<VetPalette> {
  const VetPalette({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.ink,
    required this.muted,
    required this.outline,
    required this.primary,
    required this.primarySoft,
    required this.accent,
    required this.onAccent,
    required this.shadow,
  });

  /// Світла тема: чистий фон #F8FAFC, картки #FFFFFF, текст #0F172A (контраст 17,9 : 1).
  static const light = VetPalette(
    background: Color(0xFFF8FAFC),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF1F5F9),
    ink: Color(0xFF0F172A),
    muted: Color(0xFF475569), // 7,2 : 1 на фоні
    outline: Color(0xFFE2E8F0),
    primary: Color(0xFF0F766E),
    primarySoft: Color(0xFFCCFBF1),
    accent: Color(0xFFC2410C), // білий текст 5,2 : 1 (WCAG AA)
    onAccent: Color(0xFFFFFFFF),
    shadow: Color(0x140F172A),
  );

  /// Темна тема: графітовий фон #0B1120, картки #1E293B, текст #F1F5F9 (контраст 17,0 : 1);
  /// акценти приглушені (без «кислотних» кольорів), на акцентній кнопці – темний текст.
  static const dark = VetPalette(
    background: Color(0xFF0B1120),
    surface: Color(0xFF1E293B),
    surfaceAlt: Color(0xFF162032),
    ink: Color(0xFFF1F5F9),
    muted: Color(0xFF94A3B8), // 6,9 : 1 на фоні
    outline: Color(0xFF334155),
    primary: Color(0xFF5EEAD4),
    primarySoft: Color(0xFF134E4A),
    accent: Color(0xFFFB923C),
    onAccent: Color(0xFF0B1120), // 8,6 : 1
    shadow: Color(0x00000000),
  );

  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color ink;
  final Color muted;
  final Color outline;
  final Color primary;
  final Color primarySoft;
  final Color accent;
  final Color onAccent;
  final Color shadow;

  @override
  VetPalette copyWith({Color? background, Color? surface}) => VetPalette(
        background: background ?? this.background,
        surface: surface ?? this.surface,
        surfaceAlt: surfaceAlt,
        ink: ink,
        muted: muted,
        outline: outline,
        primary: primary,
        primarySoft: primarySoft,
        accent: accent,
        onAccent: onAccent,
        shadow: shadow,
      );

  @override
  VetPalette lerp(ThemeExtension<VetPalette>? other, double t) {
    if (other is! VetPalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return VetPalette(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceAlt: mix(surfaceAlt, other.surfaceAlt),
      ink: mix(ink, other.ink),
      muted: mix(muted, other.muted),
      outline: mix(outline, other.outline),
      primary: mix(primary, other.primary),
      primarySoft: mix(primarySoft, other.primarySoft),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      shadow: mix(shadow, other.shadow),
    );
  }
}

/// Типографічна шкала: H1 36 / основний текст 16 (2,25 : 1), ПЗ № 19.
class VetType {
  const VetType(this.p);

  final VetPalette p;

  TextStyle get h1 => TextStyle(
      fontSize: 34,
      height: 1.15,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
      color: p.ink);
  TextStyle get h2 =>
      TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: p.ink);
  TextStyle get body => TextStyle(fontSize: 16, height: 1.45, color: p.ink);
  TextStyle get caption => TextStyle(fontSize: 14, color: p.muted);
  TextStyle get overline => TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.1,
      color: p.primary);
  TextStyle get cardName =>
      TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: p.ink);
}

extension VetThemeContext on BuildContext {
  VetPalette get palette => Theme.of(this).extension<VetPalette>()!;
  VetType get type => VetType(palette);
}

ThemeData buildVetTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? VetPalette.dark : VetPalette.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: VetPalette.light.primary,
    brightness: brightness,
  ).copyWith(
    primary: p.primary,
    surface: p.surface,
    onSurface: p.ink,
    outline: p.outline,
  );
  OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: 1.4));
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.background,
    extensions: [p],
    appBarTheme: AppBarTheme(
      backgroundColor: p.background,
      foregroundColor: p.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surfaceAlt,
      labelStyle: TextStyle(color: p.muted),
      border: border(p.outline),
      enabledBorder: border(p.outline),
      focusedBorder: border(p.primary),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.ink,
      contentTextStyle: TextStyle(color: p.background, fontSize: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    }),
  );
}
