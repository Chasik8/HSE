import 'package:flutter/material.dart';

import '../models/rated_cat.dart';
import 'theme.dart';
import 'widgets/cat_photo.dart';

class MatchPage extends StatelessWidget {
  const MatchPage({super.key, required this.cat});

  final RatedCat cat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            Text(
              'Ваш кот найден!',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Он победил в ${cat.wins} дуэлях и набрал рейтинг ${cat.rating.round()}.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: AspectRatio(
                aspectRatio: 1,
                child: CatPhoto(url: cat.imageUrl),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              cat.breedName ?? unknownBreedLabel,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Продолжить подбор'),
            ),
          ],
        ),
      ),
    );
  }
}
