import 'package:flutter/material.dart';

import '../models/cat.dart';
import '../state/breeds_controller.dart';
import 'theme.dart';
import 'widgets/breed_facts.dart';
import 'widgets/cat_photo.dart';

/// Тот же объект Cat, что на карточке, поэтому фото и порода совпадают.
/// Если каталог пород загружен, описание берётся оттуда: там есть вес и рост.
class CatDetailsPage extends StatelessWidget {
  const CatDetailsPage({super.key, required this.cat, required this.catalog});

  final Cat cat;
  final BreedsController catalog;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(cat.breed?.name ?? 'Котик')),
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
          ListenableBuilder(
            listenable: catalog,
            builder: (context, _) {
              final short = cat.breed;
              if (short == null) {
                return Text(
                  '$unknownBreedLabel: сервер не прислал о ней данных.',
                  style: theme.textTheme.bodyLarge,
                );
              }
              return BreedFacts(breed: catalog.byId(short.id) ?? short);
            },
          ),
        ],
      ),
    );
  }
}
