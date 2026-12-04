import 'package:flutter/material.dart';

import '../state/duel_controller.dart';

class DuelRatingPage extends StatelessWidget {
  const DuelRatingPage({super.key, required this.controller});

  final DuelController controller;

  Future<void> _confirmReset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Сбросить рейтинг?'),
        content: const Text('Все результаты дуэлей будут удалены.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Сбросить'),
          ),
        ],
      ),
    );
    if (ok == true) controller.reset();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final top = controller.top;
        final breeds = controller.favoriteBreeds;
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Рейтинг'),
            actions: [
              if (top.isNotEmpty)
                IconButton(
                  tooltip: 'Сбросить',
                  icon: const Icon(Icons.restart_alt),
                  onPressed: () => _confirmReset(context),
                ),
            ],
          ),
          body: top.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'Сыграйте несколько дуэлей, и здесь появятся ваши любимцы.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    if (breeds.isNotEmpty) ...[
                      _Header(text: 'Любимые породы'),
                      for (final (name, rating) in breeds)
                        ListTile(
                          leading: const Icon(Icons.pets),
                          title: Text(name),
                          trailing: Text(
                            '${rating.round()}',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                    ],
                    _Header(text: 'Лучшие коты'),
                    for (final cat in top)
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer,
                          foregroundImage: NetworkImage(cat.imageUrl),
                          // Если фото не загрузится, останется иконка под ним.
                          onForegroundImageError: (_, _) {},
                          child: const Icon(Icons.pets, size: 18),
                        ),
                        title: Text(cat.breedName ?? 'Порода неизвестна'),
                        subtitle: Text('Побед ${cat.wins} из ${cat.games}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (cat.matched)
                              Icon(
                                Icons.star_rounded,
                                color: theme.colorScheme.primary,
                              ),
                            const SizedBox(width: 4),
                            Text(
                              '${cat.rating.round()}',
                              style: theme.textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
