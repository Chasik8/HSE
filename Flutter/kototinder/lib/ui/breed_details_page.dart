import 'package:flutter/material.dart';

import '../models/breed.dart';
import 'widgets/breed_facts.dart';
import 'widgets/cat_photo.dart';

class BreedDetailsPage extends StatelessWidget {
  const BreedDetailsPage({super.key, required this.breed});

  final Breed breed;

  @override
  Widget build(BuildContext context) {
    final imageUrl = breed.imageUrl;
    return Scaffold(
      appBar: AppBar(title: Text(breed.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (imageUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: CatPhoto(url: imageUrl),
              ),
            ),
            const SizedBox(height: 20),
          ],
          BreedFacts(breed: breed),
        ],
      ),
    );
  }
}
