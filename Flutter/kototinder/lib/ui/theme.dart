import 'package:flutter/material.dart';

/// Общий визуальный язык приложения.
class AppColors {
  static const accent = Color(0xFFE8643A);
  static const like = Color(0xFF2E9E6B);
  static const nope = Color(0xFFD9534F);
  static const paper = Color(0xFFFFF7F0);
}

const unknownBreedLabel = 'Порода неизвестна';

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    surface: AppColors.paper,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.paper,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: scheme.primaryContainer,
    ),
  );
}

/// В альбомной ориентации карточки раскладываются по горизонтали.
bool isLandscape(BuildContext context) =>
    MediaQuery.orientationOf(context) == Orientation.landscape;
