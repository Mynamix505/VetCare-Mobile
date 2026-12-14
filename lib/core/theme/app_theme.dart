import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFF16796C);
  static const background = Color(0xFFF5F8F7);
  static const ink = Color(0xFF17332F);
  // ПЗ № 19: акцентний колір лише для цільової дії, нейтральний – для другорядних.
  static const accent =
      Color(0xFFC2410C); // контраст з білим текстом 5,2 : 1 (WCAG AA)
  static const muted = Color(0xFF55615F); // контраст на background 6,0 : 1
  static const surface = Color(0xFFFFFFFF);
  static const outline = Color(0xFFDCE3E1);
}

abstract final class AppTextStyles {
  static const title = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
  static const cardTitle = TextStyle(fontSize: 20, fontWeight: FontWeight.w600);

  // Типографічна шкала нового UI: H1 у 2,25 раза більший за основний текст (36 / 16).
  static const h1 = TextStyle(
    fontSize: 36,
    height: 1.15,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );
  static const h2 = TextStyle(
      fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.ink);
  static const body =
      TextStyle(fontSize: 16, height: 1.4, color: AppColors.ink);
  static const caption = TextStyle(fontSize: 14, color: AppColors.muted);
  static const cardName = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
}

ThemeData buildAppTheme() => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        centerTitle: false,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    );
