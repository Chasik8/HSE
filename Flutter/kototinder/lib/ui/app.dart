import 'package:flutter/material.dart';

import '../state/breeds_controller.dart';
import '../state/duel_controller.dart';
import '../state/swipe_controller.dart';
import 'home_page.dart';

class AppColors {
  static const accent = Color(0xFFE8643A);
  static const like = Color(0xFF2E9E6B);
  static const nope = Color(0xFFD9534F);
  static const paper = Color(0xFFFFF7F0);
}

/// Контроллеры живут здесь, выше навигатора, поэтому переходы их не сбрасывают.
class KototinderApp extends StatelessWidget {
  const KototinderApp({
    super.key,
    required this.swipe,
    required this.duel,
    required this.breeds,
  });

  final SwipeController swipe;
  final DuelController duel;
  final BreedsController breeds;

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      surface: AppColors.paper,
    );
    return MaterialApp(
      title: 'Кототиндер',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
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
      ),
      home: HomePage(swipe: swipe, duel: duel, breeds: breeds),
    );
  }
}
