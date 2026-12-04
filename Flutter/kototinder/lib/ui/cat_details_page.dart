import 'package:flutter/material.dart';

import '../models/cat.dart';
import 'widgets/breed_facts.dart';
import 'widgets/cat_photo.dart';

/// Тот же объект Cat, что на карточке, поэтому фото и порода совпадают.
class CatDetailsPage extends StatelessWidget {
  const CatDetailsPage({super.key, required this.cat});

  final Cat cat;

  @override
  Widget build(BuildContext context) {
    final breed = cat.breed;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(breed?.name ?? 'Котик')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: AspectRatio(
              aspectRatio: cat.aspectRatio,
              child: Hero(
                tag: cat.id,
                child: CatPhoto(url: cat.imageUrl),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (breed == null)
            Text(
              'Порода неизвестна: сервер не прислал о ней данных.',
              style: theme.textTheme.bodyLarge,
            )
          else ...[
            Text(breed.name, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 12),
            BreedFacts(breed: breed),
          ],
        ],
      ),
    );
  }
}
