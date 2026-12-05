import 'package:flutter/material.dart';

import '../state/breeds_controller.dart';
import '../state/duel_controller.dart';
import '../state/swipe_controller.dart';
import 'breeds_page.dart';
import 'duel_page.dart';
import 'swipe_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.swipe,
    required this.duel,
    required this.breeds,
  });

  final SwipeController swipe;
  final DuelController duel;
  final BreedsController breeds;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;

  void _select(int index) {
    if (index == 1) widget.duel.ensureStarted();
    if (index == 2) widget.breeds.ensureLoaded();
    setState(() => _tab = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          SwipePage(controller: widget.swipe, catalog: widget.breeds),
          DuelPage(controller: widget.duel, active: _tab == 1),
          BreedsPage(controller: widget.breeds),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _select,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            selectedIcon: Icon(Icons.pets),
            label: 'Коты',
          ),
          const NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events),
            label: 'Дуэль',
          ),
          Semantics(
            identifier: 'breeds_tab',
            child: const NavigationDestination(
              key: ValueKey('breeds_tab'),
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book),
              label: 'Породы',
            ),
          ),
        ],
      ),
    );
  }
}
