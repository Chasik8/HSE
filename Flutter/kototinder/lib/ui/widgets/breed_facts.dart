import 'package:flutter/material.dart';

import '../../models/breed.dart';

/// Описание породы: общий блок для деталей кота и деталей породы.
class BreedFacts extends StatelessWidget {
  const BreedFacts({super.key, required this.breed});

  final Breed breed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final facts = [
      ('Происхождение', breed.origin),
      ('Группа', breed.group),
      ('Продолжительность жизни', _withUnit(breed.lifeSpan, 'лет')),
      ('Вес', _withUnit(breed.weightKg, 'кг')),
      ('Рост в холке', _withUnit(breed.heightCm, 'см')),
      ('Другие названия', breed.altNames),
    ];
    final levels = [
      ('Энергия', breed.energy),
      ('Ласковость', breed.affection),
      ('Интеллект', breed.intelligence),
      ('Ладит с детьми', breed.childFriendly),
    ];
    final traits = breed.temperament
        ?.split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (breed.description != null) ...[
          Text(breed.description!, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 16),
        ],
        if (traits != null && traits.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final trait in traits)
                Chip(
                  label: Text(trait),
                  visualDensity: VisualDensity.compact,
                  side: BorderSide.none,
                  backgroundColor: theme.colorScheme.primaryContainer,
                ),
            ],
          ),
          const SizedBox(height: 20),
        ],
        for (final (label, value) in facts)
          if (value != null) _Fact(label: label, value: value),
        for (final (label, level) in levels)
          if (level != null) _Level(label: label, level: level),
        if (breed.history != null) ...[
          const SizedBox(height: 8),
          Text('История', style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(breed.history!, style: theme.textTheme.bodyMedium),
        ],
        if (breed.wikipediaUrl != null) ...[
          const SizedBox(height: 12),
          SelectableText(
            breed.wikipediaUrl!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ],
    );
  }

  static String? _withUnit(String? value, String unit) =>
      value == null ? null : '${value.replaceAll(' - ', '-')} $unit';
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}

class _Level extends StatelessWidget {
  const _Level({required this.label, required this.level});

  final String label;
  final int level;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: '$label: $level из 5',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            for (var i = 1; i <= 5; i++)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Icon(
                  i <= level ? Icons.pets : Icons.pets_outlined,
                  size: 20,
                  color: i <= level ? colors.primary : colors.outlineVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
