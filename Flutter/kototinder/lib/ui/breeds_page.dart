import 'package:flutter/material.dart';

import '../models/breed.dart';
import '../state/breeds_controller.dart';
import 'breed_details_page.dart';
import 'widgets/status_views.dart';

class BreedsPage extends StatelessWidget {
  const BreedsPage({super.key, required this.controller});

  final BreedsController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Породы')),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final breeds = controller.breeds;
          if (breeds.isNotEmpty) return _BreedList(breeds: breeds);
          final error = controller.error;
          return error == null
              ? const LoadingView(text: 'Загружаем породы...')
              : ErrorView(error: error, onRetry: controller.load);
        },
      ),
    );
  }
}

class _BreedList extends StatelessWidget {
  const _BreedList({required this.breeds});

  final List<Breed> breeds;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: breeds.length,
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
      itemBuilder: (context, index) {
        final breed = breeds[index];
        final imageUrl = breed.imageUrl;
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: colors.primaryContainer,
            foregroundImage: imageUrl == null ? null : NetworkImage(imageUrl),
            // Если фото не загрузится, останется буква породы под ним.
            onForegroundImageError: imageUrl == null ? null : (_, _) {},
            child: ExcludeSemantics(child: Text(breed.name.characters.first)),
          ),
          title: Text(breed.name),
          subtitle: switch (breed.origin) {
            final origin? => Text(origin),
            null => null,
          },
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => BreedDetailsPage(breed: breed),
            ),
          ),
        );
      },
    );
  }
}
