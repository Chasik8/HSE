import 'package:flutter/material.dart';

import '../state/breeds_controller.dart';
import '../state/duel_controller.dart';
import '../state/swipe_controller.dart';
import 'home_page.dart';
import 'theme.dart';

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
    return MaterialApp(
      title: 'Кототиндер',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: HomePage(swipe: swipe, duel: duel, breeds: breeds),
    );
  }
}
